import 'dart:math';

import 'package:gwarere_server/src/games/game_registry.dart';
import 'package:gwarere_server/src/games/xo/xo_engine.dart';
import 'package:gwarere_server/src/games/xo/xo_rules.dart';
import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:gwarere_server/src/rooms/room_service.dart';
import 'package:serverpod/protocol.dart' show FutureCallEntry;
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given an X and O room',
    (sessionBuilder, endpoints) {
      final session = sessionBuilder.build();

      late DateTime now;
      late RoomService rooms;

      Future<FutureCallEntry?> timerEntry(int roomId) {
        return FutureCallEntry.db.findFirstRow(
          session,
          where: (t) => t.identifier.equals('room_timer_$roomId'),
        );
      }

      Future<RoomView> roomView(int roomId) async {
        final view = await rooms.viewFor(session, roomId, 'host-1');
        expect(view, isNotNull);
        return view!;
      }

      Future<XoView> gameView(int roomId, String userId) async {
        final view = await rooms.viewFor(session, roomId, userId);
        expect(view, isNotNull);
        return view!.gameView! as XoView;
      }

      Future<Map<String, int>> scores(int roomId) async {
        final players = await Player.db.find(
          session,
          where: (t) => t.roomId.equals(roomId),
        );
        return {for (final player in players) player.userId: player.score};
      }

      Future<int> createStartedRoom() async {
        final created = await rooms.createRoom(
          session,
          userId: 'host-1',
          name: 'Ada',
          character: 'ada',
          gameId: 'xo',
          duplicatePoints: 5,
        );
        await rooms.joinRoom(
          session,
          userId: 'guest-1',
          code: created.code,
          name: 'Tobi',
          character: 'kofi',
        );
        await rooms.startGame(
          session,
          userId: 'host-1',
          roomId: created.roomId,
        );
        return created.roomId;
      }

      /// host-1 (X) takes the top row while guest-1 (O) works the middle
      /// column: 0, 3, 1, 4, 2.
      Future<int> hostWinsMatch() async {
        final roomId = await createStartedRoom();
        for (final (userId, cell) in [
          ('host-1', 0),
          ('guest-1', 3),
          ('host-1', 1),
          ('guest-1', 4),
          ('host-1', 2),
        ]) {
          await rooms.act(
            session,
            userId: userId,
            roomId: roomId,
            action: PlaceMark(cell: cell),
          );
        }
        expect((await gameView(roomId, 'host-1')).phase, XoPhase.results);
        return roomId;
      }

      Matcher roomError(RoomErrorCode code, String message) {
        return isA<RoomException>()
            .having((e) => e.code, 'code', code)
            .having((e) => e.message, 'message', message);
      }

      setUp(() async {
        await FutureCallEntry.db.deleteWhere(session, where: (t) => t.id > 0);
        await Round.db.deleteWhere(session, where: (t) => t.id > 0);
        await Player.db.deleteWhere(session, where: (t) => t.id > 0);
        await Room.db.deleteWhere(session, where: (t) => t.id > 0);

        now = DateTime.utc(2026, 1, 1, 12);
        rooms = RoomService(
          random: Random(9),
          clock: () => now,
          games: GameRegistry([XoEngine()]),
        );
      });

      test(
        'then the turn timer starts with the game and restarts on every move',
        () async {
          final roomId = await createStartedRoom();

          // The first move has the full turn timer from the moment the
          // game starts.
          var entry = await timerEntry(roomId);
          expect(entry, isNotNull);
          expect(
            entry!.time.toUtc(),
            now.add(XoRules.moveTime),
          );
          expect(entry.serializedObject, contains('"phase":"playing"'));
          expect(
            (await roomView(roomId)).secondsLeft,
            XoRules.moveTime.inSeconds,
          );

          var view = await gameView(roomId, 'host-1');
          expect(view.phase, XoPhase.playing);
          expect(view.xId, 'host-1');
          expect(view.toMoveId, 'host-1');
          expect(view.board, List.filled(9, 0));

          // host-1 opens as X; the guest moving first is refused.
          await expectLater(
            rooms.act(
              session,
              userId: 'guest-1',
              roomId: roomId,
              action: PlaceMark(cell: 0),
            ),
            throwsA(
              roomError(RoomErrorCode.invalidInput, 'It is not your turn.'),
            ),
          );

          now = now.add(const Duration(seconds: 10));
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: PlaceMark(cell: 0),
          );
          // Every move restarts the timer for the player now to move.
          entry = await timerEntry(roomId);
          expect(entry!.time.toUtc(), now.add(XoRules.moveTime));
          view = await gameView(roomId, 'guest-1');
          expect(view.board[0], 1);
          expect(view.toMoveId, 'guest-1');

          await expectLater(
            rooms.act(
              session,
              userId: 'guest-1',
              roomId: roomId,
              action: PlaceMark(cell: 0),
            ),
            throwsA(
              roomError(RoomErrorCode.invalidInput, 'That square is taken.'),
            ),
          );

          now = now.add(const Duration(seconds: 5));
          await rooms.act(
            session,
            userId: 'guest-1',
            roomId: roomId,
            action: PlaceMark(cell: 4),
          );
          entry = await timerEntry(roomId);
          expect(entry!.time.toUtc(), now.add(XoRules.moveTime));
          view = await gameView(roomId, 'host-1');
          expect(view.board[4], 2);
          expect(view.toMoveId, 'host-1');
        },
      );

      test(
        'then running out of time on your move forfeits the match',
        () async {
          final roomId = await createStartedRoom();
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: PlaceMark(cell: 0),
          );

          // The guest never answers the bell: the player to move is the
          // one who ran out, so the match goes to their opponent.
          now = now.add(XoRules.moveTime);
          await rooms.handleDeadline(
            session,
            RoundDeadline(roomId: roomId, roundNumber: 1, phase: 'playing'),
          );

          final view = await gameView(roomId, 'guest-1');
          expect(view.phase, XoPhase.results);
          expect(view.winnerId, 'host-1');
          expect(view.roundPoints, {'host-1': 10, 'guest-1': 0});
          expect(await scores(roomId), {'host-1': 10, 'guest-1': 0});
          expect(await timerEntry(roomId), isNull);

          // A late deadline for the match it just closed changes nothing.
          final version = (await roomView(roomId)).version;
          await rooms.handleDeadline(
            session,
            RoundDeadline(roomId: roomId, roundNumber: 1, phase: 'playing'),
          );
          expect((await roomView(roomId)).version, version);
        },
      );

      test(
        'then a won match scores and the host starts the next one',
        () async {
          final roomId = await hostWinsMatch();

          expect(await scores(roomId), {'host-1': 10, 'guest-1': 0});
          expect(await timerEntry(roomId), isNull);

          // Only the host moves the game on, and only from results.
          await expectLater(
            rooms.act(
              session,
              userId: 'host-1',
              roomId: roomId,
              action: PlaceMark(cell: 5),
            ),
            throwsA(
              roomError(RoomErrorCode.invalidInput, 'This match is over.'),
            ),
          );
          await expectLater(
            rooms.nextRound(session, userId: 'guest-1', roomId: roomId),
            throwsA(
              roomError(
                RoomErrorCode.notAllowed,
                'Only the host can start the next round.',
              ),
            ),
          );

          now = now.add(const Duration(seconds: 3));
          await rooms.nextRound(session, userId: 'host-1', roomId: roomId);

          final next = await gameView(roomId, 'guest-1');
          expect(next.phase, XoPhase.playing);
          expect(next.roundNumber, 2);
          expect(next.board, List.filled(9, 0));
          expect(next.roundPoints, isEmpty);
          // Match two swaps the mark: the guest opens as X.
          expect(next.xId, 'guest-1');
          expect(next.toMoveId, 'guest-1');
          final entry = await timerEntry(roomId);
          expect(entry!.time.toUtc(), now.add(XoRules.moveTime));
          expect(entry.serializedObject, contains('"roundNumber":2'));

          await expectLater(
            rooms.act(
              session,
              userId: 'host-1',
              roomId: roomId,
              action: PlaceMark(cell: 0),
            ),
            throwsA(
              roomError(RoomErrorCode.invalidInput, 'It is not your turn.'),
            ),
          );
        },
      );

      test('then only an exactly two-player room may start', () async {
        final created = await rooms.createRoom(
          session,
          userId: 'host-1',
          name: 'Ada',
          character: 'ada',
          gameId: 'xo',
          duplicatePoints: 5,
        );

        // One player alone...
        await expectLater(
          rooms.startGame(session, userId: 'host-1', roomId: created.roomId),
          throwsA(
            roomError(
              RoomErrorCode.invalidInput,
              'X and O is a two-player game.',
            ),
          ),
        );

        // ...and three players are both refused.
        await rooms.joinRoom(
          session,
          userId: 'guest-1',
          code: created.code,
          name: 'Tobi',
          character: 'kofi',
        );
        await rooms.joinRoom(
          session,
          userId: 'guest-2',
          code: created.code,
          name: 'Kemi',
          character: 'ada',
        );
        await expectLater(
          rooms.startGame(session, userId: 'host-1', roomId: created.roomId),
          throwsA(
            roomError(
              RoomErrorCode.invalidInput,
              'X and O is a two-player game.',
            ),
          ),
        );
      });

      test('then the host may still end the game between matches', () async {
        final roomId = await hostWinsMatch();

        await expectLater(
          rooms.endGame(session, userId: 'guest-1', roomId: roomId),
          throwsA(
            roomError(
              RoomErrorCode.notAllowed,
              'Only the host can end the game.',
            ),
          ),
        );
        await rooms.endGame(session, userId: 'host-1', roomId: roomId);

        final view = await roomView(roomId);
        expect(view.status, RoomStatus.finished);
        expect(await scores(roomId), {'host-1': 10, 'guest-1': 0});
        await expectLater(
          rooms.nextRound(session, userId: 'host-1', roomId: roomId),
          throwsA(
            roomError(RoomErrorCode.notAllowed, 'The game is over.'),
          ),
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
