import 'dart:math';

import 'package:serverpod/serverpod.dart';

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
  }) : _random = random ?? Random.secure(),
       _clock = clock ?? DateTime.now,
       _joinLimiter = joinLimiter ?? JoinAttemptLimiter();

  final Random _random;
  final DateTime Function() _clock;
  final JoinAttemptLimiter _joinLimiter;

  Future<CreatedRoom> createRoom(
    Session session, {
    required String userId,
    required String name,
    required String gameId,
    required int duplicatePoints,
  }) async {
    final cleanName = RoomRules.validateName(name);
    final cleanGameId = RoomRules.validateGameId(gameId);
    RoomRules.validateDuplicatePoints(duplicatePoints);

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
            Player(roomId: id, userId: userId, name: cleanName, score: 0),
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
  }) async {
    final cleanName = RoomRules.validateName(name);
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

        Player? existing;
        for (final player in players) {
          if (player.userId == userId) {
            existing = player;
            break;
          }
        }

        if (existing != null) {
          // Coming back to a room you are already in is not an error. Only a
          // changed name is worth a new version and a broadcast.
          if (existing.name == cleanName) {
            return (roomId: roomId, version: null);
          }
          await Player.db.updateRow(
            session,
            existing.copyWith(name: cleanName),
            transaction: transaction,
          );
        } else {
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

      // The host owns the room: when they go, everyone else is let go with
      // them rather than handed to a player who never asked to run it. The
      // last member leaving does the same thing.
      if (room.hostId == userId || remaining.isEmpty) {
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
        return (version: room.version);
      }

      final updatedRoom = await Room.db.updateRow(
        session,
        room.copyWith(version: room.version + 1),
        transaction: transaction,
      );
      return (version: updatedRoom.version);
    });

    await _announce(session, roomId, outcome.version);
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
          score: player.score,
          isHost: player.userId == room.hostId,
        ),
      );
    }
    if (!isMember) return null;

    return RoomView(
      roomId: roomId,
      code: room.code,
      status: room.status,
      hostId: room.hostId,
      gameId: room.gameId,
      duplicatePoints: room.duplicatePoints,
      players: playerViews,
      version: room.version,
    );
  }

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
