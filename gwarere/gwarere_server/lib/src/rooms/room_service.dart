import 'dart:convert';
import 'dart:math';

import 'package:serverpod/serverpod.dart';

import '../games/game_engine.dart';
import '../games/game_registry.dart';
import '../generated/future_calls.dart' show ServerpodFutureCallsGetter;
import '../generated/protocol.dart';
import 'join_attempt_limiter.dart';
import 'room_rules.dart';

class _UnknownRoom implements Exception {
  const _UnknownRoom();
}

/// Owns every change to rooms, players and rounds.
///
/// A room change opens a transaction, locks the room row, saves, adds one to
/// the version, commits, and only then tells watchers to reload their view.
class RoomService {
  RoomService({
    Random? random,
    DateTime Function()? clock,
    JoinAttemptLimiter? joinLimiter,
    GameRegistry? games,
  }) : _random = random ?? Random.secure(),
       _clock = clock ?? DateTime.now,
       _joinLimiter = joinLimiter ?? JoinAttemptLimiter(),
       _games = games ?? GameRegistry.defaults();

  final Random _random;
  final DateTime Function() _clock;
  final JoinAttemptLimiter _joinLimiter;
  final GameRegistry _games;

  Future<CreatedRoom> createRoom(
    Session session, {
    required String userId,
    required String name,
    required String character,
    required String gameId,
    required int duplicatePoints,
  }) async {
    final cleanName = RoomRules.validateName(name);
    final cleanCharacter = RoomRules.validateCharacter(character);
    final cleanGameId = RoomRules.validateGameId(gameId);
    RoomRules.validateDuplicatePoints(duplicatePoints);
    if (_games.byId(cleanGameId) == null) {
      throw RoomException(
        code: RoomErrorCode.invalidInput,
        message: RoomRules.gameUnavailableMessage,
      );
    }

    Object? lastError;
    StackTrace? lastStack;
    for (var attempt = 0; attempt < RoomRules.maxCodeAttempts; attempt++) {
      final code = _generateCode();
      try {
        final roomId = await session.db.transaction((transaction) async {
          final room = await Room.db.insertRow(
            session,
            Room(
              code: code,
              hostId: userId,
              status: RoomStatus.lobby,
              gameId: cleanGameId,
              duplicatePoints: duplicatePoints,
              version: 0,
            ),
            transaction: transaction,
          );
          final id = room.id!;
          await Player.db.insertRow(
            session,
            Player(
              roomId: id,
              userId: userId,
              name: cleanName,
              character: cleanCharacter,
              score: 0,
            ),
            transaction: transaction,
          );
          return id;
        });

        await _announce(session, roomId, 0);
        return CreatedRoom(roomId: roomId, code: code);
      } catch (error, stackTrace) {
        lastError = error;
        lastStack = stackTrace;

        // A collision on the unique room code is the one failure worth
        // retrying. Anything else (such as a lost database) is rethrown.
        final existing = await Room.db.findFirstRow(
          session,
          where: (t) => t.code.equals(code),
        );
        if (existing == null) {
          Error.throwWithStackTrace(error, stackTrace);
        }
      }
    }

    Error.throwWithStackTrace(
      lastError ?? Exception('Could not create a room.'),
      lastStack ?? StackTrace.current,
    );
  }

  Future<int> joinRoom(
    Session session, {
    required String userId,
    required String code,
    required String name,
    required String character,
  }) async {
    final cleanName = RoomRules.validateName(name);
    final cleanCharacter = RoomRules.validateCharacter(character);
    final cleanCode = RoomRules.normalizeCode(code);
    final now = _clock();
    _joinLimiter.ensureAllowed(userId, now: now);

    ({int roomId, int? version}) outcome;
    try {
      outcome = await session.db.transaction((transaction) async {
        final room = RoomRules.isWellFormedCode(cleanCode)
            ? await Room.db.findFirstRow(
                session,
                where: (t) => t.code.equals(cleanCode),
                transaction: transaction,
                lockMode: LockMode.forUpdate,
              )
            : null;
        if (room == null) throw const _UnknownRoom();

        final roomId = room.id!;
        final players = await Player.db.find(
          session,
          where: (t) => t.roomId.equals(roomId),
          orderBy: (t) => t.id,
          transaction: transaction,
        );

        // check if the user already exists in the room
        Player? existing;
        for (final player in players) {
          if (player.userId == userId) {
            existing = player;
            break;
          }
        }

        if (existing != null) {
          // Coming back to a room you are already in is not an error. Only a
          // changed name or character is worth a new version and a broadcast.
          if (existing.name == cleanName &&
              existing.character == cleanCharacter) {
            return (roomId: roomId, version: null);
          }

          // if there is a change in the username or character then a new version
          // is created and broadcasted

          await Player.db.updateRow(
            session,
            existing.copyWith(
              name: cleanName,
              character: cleanCharacter,
            ),
            transaction: transaction,
          );
        } else {
          /// if the room is not in lobby stage, throw [RoomErrorCode.alreadyStarted]
          ///
          if (room.status != RoomStatus.lobby) {
            throw RoomException(
              code: RoomErrorCode.alreadyStarted,
              message: RoomRules.alreadyStartedMessage,
            );
          }
          await Player.db.insertRow(
            session,
            Player(
              roomId: roomId,
              userId: userId,
              name: cleanName,
              character: cleanCharacter,
              score: 0,
            ),
            transaction: transaction,
          );
        }

        final updatedRoom = await Room.db.updateRow(
          session,
          room.copyWith(version: room.version + 1),
          transaction: transaction,
        );
        return (roomId: roomId, version: updatedRoom.version);
      });
    } on _UnknownRoom {
      _joinLimiter.recordFailure(userId, now: now);
      throw RoomException(
        code: RoomErrorCode.roomNotFound,
        message: RoomRules.unknownRoomMessage,
      );
    }

    _joinLimiter.recordSuccess(userId);
    final version = outcome.version;
    if (version != null) {
      await _announce(session, outcome.roomId, version);
    }
    return outcome.roomId;
  }

  /// The first event is the current view, so a reconnect needs no special
  /// server code. Later events follow changes announced to this room.
  Stream<RoomView> watchRoom(
    Session session, {
    required String userId,
    required int roomId,
  }) async* {
    await requireMember(session, roomId, userId);
    final changes = session.messages.createStream<RoomChanged>(
      RoomRules.channelFor(roomId),
    );

    final first = await viewFor(session, roomId, userId);
    if (first == null) return;
    yield first;

    await for (final _ in changes) {
      final view = await viewFor(session, roomId, userId);
      // The caller left or the room was removed: close their stream cleanly.
      if (view == null) break;
      yield view;
    }
  }

  Future<void> leaveRoom(
    Session session, {
    required String userId,
    required int roomId,
  }) async {
    final now = _clock();
    final outcome = await session.db.transaction((transaction) async {
      final room = await Room.db.findById(
        session,
        roomId,
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (room == null) {
        throw RoomException(
          code: RoomErrorCode.roomNotFound,
          message: RoomRules.roomGoneMessage,
        );
      }

      final players = await Player.db.find(
        session,
        where: (t) => t.roomId.equals(roomId),
        orderBy: (t) => t.id,
        transaction: transaction,
      );

      Player? leaver;
      final remaining = <Player>[];
      for (final player in players) {
        if (player.userId == userId) {
          leaver = player;
        } else {
          remaining.add(player);
        }
      }
      if (leaver == null) {
        throw RoomException(
          code: RoomErrorCode.notMember,
          message: RoomRules.notMemberMessage,
        );
      }

      await Player.db.deleteRow(session, leaver, transaction: transaction);

      // The host owns the room: when they go, everyone else is removed from the room
      //

      if (room.hostId == userId || remaining.isEmpty) {
        // delete all rows in the db associated with the room
        await Player.db.deleteWhere(
          session,
          where: (t) => t.roomId.equals(roomId),
          transaction: transaction,
          noReturn: true,
        );
        await Round.db.deleteWhere(
          session,
          where: (t) => t.roomId.equals(roomId),
          transaction: transaction,
          noReturn: true,
        );
        await Room.db.deleteRow(session, room, transaction: transaction);
        return (version: room.version, deleted: true, handover: null);
      }

      // Hand any role the leaver held in the running game over to someone
      // else, so a departing master cannot leave the round stuck.
      ({int roundNumber, String phase, DateTime? deadline})? handover;
      if (room.status == RoomStatus.playing) {
        final engine = _games.byId(room.gameId);
        final round = await _latestRound(
          session,
          roomId,
          transaction: transaction,
        );
        if (engine != null && round != null) {
          final state = _decode(engine, round);
          final newState = engine.onPlayerLeft(state, userId);
          final newStateJson = _encode(engine, newState);
          if (newStateJson != round.stateJson) {
            final deadline = _deadlineFor(engine, newState, now);
            await Round.db.updateRow(
              session,
              round.copyWith(stateJson: newStateJson, deadline: deadline),
              transaction: transaction,
            );
            handover = (
              roundNumber: engine.roundNumberOf(newState),
              phase: engine.phaseOf(newState),
              deadline: deadline,
            );
          }
        }
      }

      final updatedRoom = await Room.db.updateRow(
        session,
        room.copyWith(version: room.version + 1),
        transaction: transaction,
      );
      return (
        version: updatedRoom.version,
        deleted: false,
        handover: handover,
      );
    });

    await _announce(session, roomId, outcome.version);
    if (outcome.deleted) {
      await _cancelDeadline(session, roomId);
      return;
    }
    final handover = outcome.handover;
    if (handover != null) {
      // The role handover may have reset the grace: line the timer up
      // with the deadline the new holder now has.
      await _scheduleDeadline(
        session,
        roomId,
        handover.roundNumber,
        handover.phase,
        handover.deadline,
      );
    }
  }

  /// Host starts round 1 of the room's game.
  Future<void> startGame(
    Session session, {
    required String userId,
    required int roomId,
  }) async {
    final now = _clock();
    final outcome = await session.db.transaction((transaction) async {
      final room = await _lockedRoom(session, roomId, transaction);
      await _memberIn(session, roomId, userId, transaction);
      if (room.hostId != userId) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'Only the host can start the game.',
        );
      }
      if (room.status == RoomStatus.playing) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game has already started.',
        );
      }
      if (room.status == RoomStatus.finished) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game is over.',
        );
      }

      final engine = _engineFor(room.gameId);
      final players = await _playersIn(session, roomId, transaction);
      final Object state;
      try {
        state = engine.start(
          GameContext(
            playerIds: [for (final player in players) player.userId],
            duplicatePoints: room.duplicatePoints,
            random: _random,
          ),
        );
      } on GameRuleException catch (error) {
        throw RoomException(
          code: RoomErrorCode.invalidInput,
          message: error.message,
        );
      }

      final roundNumber = engine.roundNumberOf(state);
      final phase = engine.phaseOf(state);
      final deadline = _deadlineFor(engine, state, now);
      await Round.db.insertRow(
        session,
        Round(
          roomId: roomId,
          number: roundNumber,
          stateJson: _encode(engine, state),
          deadline: deadline,
        ),
        transaction: transaction,
      );
      final updatedRoom = await Room.db.updateRow(
        session,
        room.copyWith(status: RoomStatus.playing, version: room.version + 1),
        transaction: transaction,
      );
      return (
        version: updatedRoom.version,
        roundNumber: roundNumber,
        phase: phase,
        deadline: deadline,
      );
    });

    await _announce(session, roomId, outcome.version);
    await _scheduleDeadline(
      session,
      roomId,
      outcome.roundNumber,
      outcome.phase,
      outcome.deadline,
    );
  }

  /// Applies one player's move in the room's running game.
  Future<void> act(
    Session session, {
    required String userId,
    required int roomId,
    required PlayerAction action,
  }) async {
    final now = _clock();
    final outcome = await session.db.transaction((transaction) async {
      // two users can't simultaneously update the db => for go case we might implement this using Redis
      final room = await _lockedRoom(session, roomId, transaction);
      await _memberIn(session, roomId, userId, transaction);
      if (room.status == RoomStatus.lobby) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game has not started yet.',
        );
      }
      if (room.status == RoomStatus.finished) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game is over.',
        );
      }

      final engine = _engineFor(room.gameId);
      final round = await _latestRound(
        session,
        roomId,
        transaction: transaction,
      );
      if (round == null) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game has not started yet.',
        );
      }

      final state = _decode(engine, round);
      final oldPhase = engine.phaseOf(state);
      final Object newState;
      try {
        newState = engine.apply(state, userId, action);
      } on GameRuleException catch (error) {
        throw RoomException(
          code: RoomErrorCode.invalidInput,
          message: error.message,
        );
      }

      final newStateJson = _encode(engine, newState);
      if (newStateJson == round.stateJson) return null;

      final newPhase = engine.phaseOf(newState);
      final phaseChanged = newPhase != oldPhase;
      // An engine may read its deadline as an inactivity grace: any move
      // then restarts it, so a player working through the phase is never
      // timed out while an absent one still is.
      final deadlineChanged = phaseChanged || engine.restartsDeadlineOnAction;
      final newDeadline = deadlineChanged
          ? _deadlineFor(engine, newState, now)
          : round.deadline;
      await Round.db.updateRow(
        session,
        round.copyWith(stateJson: newStateJson, deadline: newDeadline),
        transaction: transaction,
      );
      if (newPhase != oldPhase) {
        await _awardRoundPoints(
          session,
          roomId,
          engine,
          newState,
          transaction,
        );
      }

      final updatedRoom = await Room.db.updateRow(
        session,
        room.copyWith(
          status: engine.isGameOver(newState)
              ? RoomStatus.finished
              : room.status,
          version: room.version + 1,
        ),
        transaction: transaction,
      );
      return (
        version: updatedRoom.version,
        roundNumber: engine.roundNumberOf(newState),
        phase: newPhase,
        deadline: newDeadline,
        phaseChanged: phaseChanged,
        deadlineChanged: deadlineChanged,
      );
    });

    if (outcome == null) return;
    await _announce(session, roomId, outcome.version);
    if (outcome.deadlineChanged) {
      await _scheduleDeadline(
        session,
        roomId,
        outcome.roundNumber,
        outcome.phase,
        outcome.deadline,
      );
    }
  }

  /// Host moves from the results screen to the next round.
  Future<void> nextRound(
    Session session, {
    required String userId,
    required int roomId,
  }) async {
    final now = _clock();
    final outcome = await session.db.transaction((transaction) async {
      final room = await _lockedRoom(session, roomId, transaction);
      await _memberIn(session, roomId, userId, transaction);
      if (room.hostId != userId) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'Only the host can start the next round.',
        );
      }
      if (room.status == RoomStatus.lobby) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game has not started yet.',
        );
      }
      if (room.status == RoomStatus.finished) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game is over.',
        );
      }

      final engine = _engineFor(room.gameId);
      final round = await _latestRound(
        session,
        roomId,
        transaction: transaction,
      );
      if (round == null) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game has not started yet.',
        );
      }

      final state = _decode(engine, round);
      final players = await _playersIn(session, roomId, transaction);
      final Object nextState;
      try {
        nextState = engine.nextRound(
          state,
          GameContext(
            playerIds: [for (final player in players) player.userId],
            duplicatePoints: room.duplicatePoints,
            random: _random,
          ),
        );
      } on GameRuleException catch (error) {
        throw RoomException(
          code: RoomErrorCode.invalidInput,
          message: error.message,
        );
      }

      final roundNumber = engine.roundNumberOf(nextState);
      final phase = engine.phaseOf(nextState);
      final deadline = _deadlineFor(engine, nextState, now);
      await Round.db.insertRow(
        session,
        Round(
          roomId: roomId,
          number: roundNumber,
          stateJson: _encode(engine, nextState),
          deadline: deadline,
        ),
        transaction: transaction,
      );
      final updatedRoom = await Room.db.updateRow(
        session,
        room.copyWith(version: room.version + 1),
        transaction: transaction,
      );
      return (
        version: updatedRoom.version,
        roundNumber: roundNumber,
        phase: phase,
        deadline: deadline,
      );
    });

    await _announce(session, roomId, outcome.version);
    await _scheduleDeadline(
      session,
      roomId,
      outcome.roundNumber,
      outcome.phase,
      outcome.deadline,
    );
  }

  /// The host ends the game early, from the results screen: the room closes
  /// with the scores so far and the standings become the final table.
  ///
  /// Only between rounds — a round in flight still has to be played out.
  Future<void> endGame(
    Session session, {
    required String userId,
    required int roomId,
  }) async {
    final outcome = await session.db.transaction((transaction) async {
      final room = await _lockedRoom(session, roomId, transaction);
      await _memberIn(session, roomId, userId, transaction);
      if (room.hostId != userId) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'Only the host can end the game.',
        );
      }
      if (room.status == RoomStatus.lobby) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game has not started yet.',
        );
      }
      if (room.status == RoomStatus.finished) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game is over.',
        );
      }

      final engine = _engineFor(room.gameId);
      final round = await _latestRound(
        session,
        roomId,
        transaction: transaction,
      );
      if (round == null) {
        throw RoomException(
          code: RoomErrorCode.notAllowed,
          message: 'The game has not started yet.',
        );
      }
      if (engine.phaseOf(_decode(engine, round)) != 'results') {
        throw RoomException(
          code: RoomErrorCode.invalidInput,
          message: 'Finish the round first.',
        );
      }

      final updatedRoom = await Room.db.updateRow(
        session,
        room.copyWith(status: RoomStatus.finished, version: room.version + 1),
        transaction: transaction,
      );
      return updatedRoom.version;
    });

    await _announce(session, roomId, outcome);
  }

  /// Closes the phase a timer was set for, if the round is still in it.
  ///
  /// The round number and phase guard make an old or repeated deadline a
  /// no-op, so a late call can never skip a phase.
  Future<void> handleDeadline(Session session, RoundDeadline deadline) async {
    final now = _clock();
    final outcome = await session.db.transaction((transaction) async {
      final room = await Room.db.findById(
        session,
        deadline.roomId,
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (room == null || room.status != RoomStatus.playing) return null;

      final engine = _games.byId(room.gameId);
      if (engine == null) return null;
      final round = await _latestRound(
        session,
        deadline.roomId,
        transaction: transaction,
      );
      if (round == null || round.number != deadline.roundNumber) return null;

      final state = _decode(engine, round);
      final oldPhase = engine.phaseOf(state);
      if (oldPhase != deadline.phase) return null;

      final newState = engine.onTimeout(state);
      final newStateJson = _encode(engine, newState);
      if (newStateJson == round.stateJson) return null;

      final newPhase = engine.phaseOf(newState);
      final newDeadline = _deadlineFor(engine, newState, now);
      await Round.db.updateRow(
        session,
        round.copyWith(stateJson: newStateJson, deadline: newDeadline),
        transaction: transaction,
      );
      if (newPhase != oldPhase) {
        await _awardRoundPoints(
          session,
          deadline.roomId,
          engine,
          newState,
          transaction,
        );
      }
      final updatedRoom = await Room.db.updateRow(
        session,
        room.copyWith(
          status: engine.isGameOver(newState)
              ? RoomStatus.finished
              : room.status,
          version: room.version + 1,
        ),
        transaction: transaction,
      );
      return (
        version: updatedRoom.version,
        roundNumber: engine.roundNumberOf(newState),
        phase: newPhase,
        deadline: newDeadline,
      );
    });

    if (outcome == null) return;
    await _announce(session, deadline.roomId, outcome.version);
    await _scheduleDeadline(
      session,
      deadline.roomId,
      outcome.roundNumber,
      outcome.phase,
      outcome.deadline,
    );
  }

  /// Throws a [RoomException] unless [roomId] exists and [userId] is in it.
  Future<Player> requireMember(
    Session session,
    int roomId,
    String userId, {
    Transaction? transaction,
  }) async {
    final room = await Room.db.findById(
      session,
      roomId,
      transaction: transaction,
    );
    if (room == null) {
      throw RoomException(
        code: RoomErrorCode.roomNotFound,
        message: RoomRules.roomGoneMessage,
      );
    }

    return _memberIn(session, roomId, userId, transaction);
  }

  /// Builds one player's view of the room. Returns null when the room is gone
  /// or [userId] is no longer a member.
  Future<RoomView?> viewFor(Session session, int roomId, String userId) async {
    final room = await Room.db.findById(session, roomId);
    if (room == null) return null;

    final players = await Player.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.id,
    );

    var isMember = false;
    final playerViews = <PlayerView>[];
    for (final player in players) {
      if (player.userId == userId) isMember = true;
      playerViews.add(
        PlayerView(
          userId: player.userId,
          name: player.name,
          character: player.character,
          score: player.score,
          isHost: player.userId == room.hostId,
        ),
      );
    }
    if (!isMember) return null;

    final round = await _latestRound(session, roomId);
    String? phase;
    int? roundNumber;
    int? secondsLeft;
    GameView? gameView;
    if (round != null) {
      final engine = _games.byId(room.gameId);
      if (engine != null) {
        final state = _decode(engine, round);
        phase = engine.phaseOf(state);
        roundNumber = engine.roundNumberOf(state);
        final deadline = round.deadline;
        if (deadline != null) {
          final millis = deadline.difference(_clock()).inMilliseconds;
          secondsLeft = millis <= 0 ? 0 : (millis / 1000).ceil();
        }
        gameView = engine.viewFor(state, userId);
      }
    }

    return RoomView(
      roomId: roomId,
      code: room.code,
      status: room.status,
      hostId: room.hostId,
      gameId: room.gameId,
      duplicatePoints: room.duplicatePoints,
      players: playerViews,
      phase: phase,
      roundNumber: roundNumber,
      secondsLeft: secondsLeft,
      gameView: gameView,
      version: room.version,
    );
  }

  Future<Room> _lockedRoom(
    Session session,
    int roomId,
    Transaction transaction,
  ) async {
    final room = await Room.db.findById(
      session,
      roomId,
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (room == null) {
      throw RoomException(
        code: RoomErrorCode.roomNotFound,
        message: RoomRules.roomGoneMessage,
      );
    }
    return room;
  }

  Future<Player> _memberIn(
    Session session,
    int roomId,
    String userId,
    Transaction? transaction,
  ) async {
    final player = await Player.db.findFirstRow(
      session,
      where: (t) => t.roomId.equals(roomId) & t.userId.equals(userId),
      transaction: transaction,
    );
    if (player == null) {
      throw RoomException(
        code: RoomErrorCode.notMember,
        message: RoomRules.notMemberMessage,
      );
    }
    return player;
  }

  Future<List<Player>> _playersIn(
    Session session,
    int roomId,
    Transaction? transaction,
  ) {
    return Player.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.id,
      transaction: transaction,
    );
  }

  Future<Round?> _latestRound(
    Session session,
    int roomId, {
    Transaction? transaction,
  }) async {
    final rounds = await Round.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.number,
      transaction: transaction,
    );
    return rounds.isEmpty ? null : rounds.last;
  }

  GameEngine<Object> _engineFor(String gameId) {
    final engine = _games.byId(gameId);
    if (engine == null) {
      throw RoomException(
        code: RoomErrorCode.invalidInput,
        message: RoomRules.gameUnavailableMessage,
      );
    }
    return engine;
  }

  Object _decode(GameEngine<Object> engine, Round round) {
    final json = jsonDecode(round.stateJson) as Map<String, dynamic>;
    return engine.decode(json);
  }

  String _encode(GameEngine<Object> engine, Object state) {
    return jsonEncode(engine.encode(state));
  }

  DateTime? _deadlineFor(
    GameEngine<Object> engine,
    Object state,
    DateTime now,
  ) {
    final duration = engine.phaseDuration(state);
    return duration == null ? null : now.add(duration);
  }

  Future<void> _awardRoundPoints(
    Session session,
    int roomId,
    GameEngine<Object> engine,
    Object state,
    Transaction transaction,
  ) async {
    final points = engine.roundPoints(state);
    if (points.isEmpty) return;
    final players = await _playersIn(session, roomId, transaction);
    for (final player in players) {
      final earned = points[player.userId] ?? 0;
      if (earned == 0) continue;
      await Player.db.updateRow(
        session,
        player.copyWith(score: player.score + earned),
        transaction: transaction,
      );
    }
  }

  Future<void> _scheduleDeadline(
    Session session,
    int roomId,
    int roundNumber,
    String phase,
    DateTime? deadline,
  ) async {
    final futures = session.serverpod.futureCalls;
    await futures.cancel(_timerId(roomId));
    if (deadline == null) return;
    await futures
        .callAtTime(deadline, identifier: _timerId(roomId))
        .roundDeadline
        .handle(
          RoundDeadline(
            roomId: roomId,
            roundNumber: roundNumber,
            phase: phase,
          ),
        );
  }

  Future<void> _cancelDeadline(Session session, int roomId) {
    return session.serverpod.futureCalls.cancel(_timerId(roomId));
  }

  String _timerId(int roomId) => 'room_timer_$roomId';

  String _generateCode() {
    final buffer = StringBuffer();
    for (var i = 0; i < RoomRules.codeLength; i++) {
      final index = _random.nextInt(RoomRules.codeAlphabet.length);
      buffer.write(RoomRules.codeAlphabet[index]);
    }
    return buffer.toString();
  }

  Future<void> _announce(Session session, int roomId, int version) async {
    await session.messages.postMessage(
      RoomRules.channelFor(roomId),
      RoomChanged(version: version),
    );
  }
}
