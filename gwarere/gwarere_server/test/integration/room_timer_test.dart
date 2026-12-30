import 'dart:math';

import 'package:gwarere_server/src/games/game_registry.dart';
import 'package:gwarere_server/src/games/npat/npat_engine.dart';
import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:gwarere_server/src/rooms/room_service.dart';
import 'package:gwarere_server/src/rooms/round_deadline_future_call.dart';
import 'package:serverpod/protocol.dart' show FutureCallEntry;
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a room with a round timer',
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

      Future<NpatView> gameView(int roomId, String userId) async {
        final view = await rooms.viewFor(session, roomId, userId);
        expect(view, isNotNull);
        return view!.gameView! as NpatView;
      }

      Future<Room> roomRow(int roomId) async {
        return (await Room.db.findById(session, roomId))!;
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
          gameId: 'npat',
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

      setUp(() async {
        await FutureCallEntry.db.deleteWhere(session, where: (t) => t.id > 0);
        await Round.db.deleteWhere(session, where: (t) => t.id > 0);
        await Player.db.deleteWhere(session, where: (t) => t.id > 0);
        await Room.db.deleteWhere(session, where: (t) => t.id > 0);

        now = DateTime.utc(2026, 1, 1, 12);
        rooms = RoomService(
          random: Random(9),
          clock: () => now,
          games: GameRegistry([
            NpatEngine(
              answeringDuration: const Duration(seconds: 30),
              reviewDuration: const Duration(seconds: 10),
              totalRounds: 2,
            ),
          ]),
        );
      });

      test(
        'then deadlines close phases, score, move rounds and finish',
        () async {
          final roomId = await createStartedRoom();

          var entry = await timerEntry(roomId);
          expect(entry, isNotNull);
          expect(entry!.name, 'RoundDeadlineHandleFutureCall');
          expect(entry.time.toUtc(), now.add(const Duration(seconds: 30)));
          expect(entry.serializedObject, contains('"roomId":$roomId'));
          expect(entry.serializedObject, contains('"roundNumber":1'));
          expect(entry.serializedObject, contains('"phase":"answering"'));

          final firstLetter = (await gameView(roomId, 'host-1')).letter;
          final versionAtStart = (await roomRow(roomId)).version;

          now = now.add(const Duration(seconds: 12));
          final countingView = await rooms.viewFor(
            session,
            roomId,
            'host-1',
          );
          expect(countingView!.secondsLeft, 18);

          // Deadlines for another phase or round do nothing.
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 1,
              phase: 'review',
            ),
          );
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 2,
              phase: 'answering',
            ),
          );
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: 99999,
              roundNumber: 1,
              phase: 'answering',
            ),
          );
          expect((await roomRow(roomId)).version, versionAtStart);
          expect((await gameView(roomId, 'host-1')).phase, NpatPhase.answering);

          // One player submits, so the timer still closes the phase.
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: SubmitAnswers(
              name: '${firstLetter}ada',
              place: '${firstLetter}ccra',
              animal: '${firstLetter}nt',
              thing: '${firstLetter}pple',
            ),
          );
          expect(
            (await gameView(roomId, 'guest-1')).phase,
            NpatPhase.answering,
          );
          expect(
            (await timerEntry(roomId))!.time.toUtc(),
            DateTime.utc(2026, 1, 1, 12, 0, 30),
          );

          now = DateTime.utc(2026, 1, 1, 12, 0, 30);
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 1,
              phase: 'answering',
            ),
          );

          expect((await gameView(roomId, 'guest-1')).phase, NpatPhase.review);
          entry = await timerEntry(roomId);
          expect(entry, isNotNull);
          expect(entry!.time.toUtc(), now.add(const Duration(seconds: 10)));
          expect(entry.serializedObject, contains('"phase":"review"'));
          expect(await scores(roomId), {'host-1': 0, 'guest-1': 0});

          // Repeating the old deadline after the phase moved on does nothing.
          final versionInReview = (await roomRow(roomId)).version;
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 1,
              phase: 'answering',
            ),
          );
          expect((await roomRow(roomId)).version, versionInReview);

          now = now.add(const Duration(seconds: 10));
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 1,
              phase: 'review',
            ),
          );

          var view = await gameView(roomId, 'host-1');
          expect(view.phase, NpatPhase.results);
          expect(view.roundPoints, {'host-1': 40, 'guest-1': 0});
          expect(await scores(roomId), {'host-1': 40, 'guest-1': 0});
          expect((await roomRow(roomId)).status, RoomStatus.playing);
          expect(await timerEntry(roomId), isNull);

          // A late review deadline cannot score the round twice.
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 1,
              phase: 'review',
            ),
          );
          expect(await scores(roomId), {'host-1': 40, 'guest-1': 0});

          now = now.add(const Duration(seconds: 5));
          await rooms.nextRound(session, userId: 'host-1', roomId: roomId);
          final secondLetter = (await gameView(roomId, 'host-1')).letter;
          expect(secondLetter, isNot(firstLetter));
          entry = await timerEntry(roomId);
          expect(entry, isNotNull);
          expect(entry!.time.toUtc(), now.add(const Duration(seconds: 30)));
          expect(entry.serializedObject, contains('"roundNumber":2'));

          // Stale calls for the previous round are ignored in round two.
          final versionRoundTwo = (await roomRow(roomId)).version;
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 1,
              phase: 'review',
            ),
          );
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 1,
              phase: 'answering',
            ),
          );
          expect((await roomRow(roomId)).version, versionRoundTwo);

          // When everyone submits, review starts early and the timer resets.
          now = now.add(const Duration(seconds: 7));
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: SubmitAnswers(
              name: '${secondLetter}ada',
              place: '${secondLetter}ccra',
              animal: '${secondLetter}nt',
              thing: '${secondLetter}pple',
            ),
          );
          await rooms.act(
            session,
            userId: 'guest-1',
            roomId: roomId,
            action: SubmitAnswers(
              name: '${secondLetter}tobi',
              place: '${secondLetter}bidjan',
              animal: '${secondLetter}pe',
              thing: '${secondLetter}able',
            ),
          );
          expect((await gameView(roomId, 'host-1')).phase, NpatPhase.review);
          entry = await timerEntry(roomId);
          expect(entry, isNotNull);
          expect(entry!.time.toUtc(), now.add(const Duration(seconds: 10)));

          now = now.add(const Duration(seconds: 10));
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 2,
              phase: 'review',
            ),
          );

          view = await gameView(roomId, 'guest-1');
          expect(view.phase, NpatPhase.results);
          expect(view.roundPoints, {'host-1': 40, 'guest-1': 40});
          expect(await scores(roomId), {'host-1': 80, 'guest-1': 40});
          expect((await roomRow(roomId)).status, RoomStatus.finished);
          expect(await timerEntry(roomId), isNull);

          // The room ignores timeouts once finished.
          final finishedVersion = (await roomRow(roomId)).version;
          await rooms.handleDeadline(
            session,
            RoundDeadline(
              roomId: roomId,
              roundNumber: 2,
              phase: 'review',
            ),
          );
          expect((await roomRow(roomId)).version, finishedVersion);
          expect(await scores(roomId), {'host-1': 80, 'guest-1': 40});
        },
      );

      test('then the future call closes the phase it was set for', () async {
        final roomId = await createStartedRoom();
        final versionAtStart = (await roomRow(roomId)).version;

        // A stale call with the wrong round number does nothing.
        await RoundDeadlineFutureCall().handle(
          session,
          RoundDeadline(
            roomId: roomId,
            roundNumber: 2,
            phase: 'answering',
          ),
        );
        expect((await roomRow(roomId)).version, versionAtStart);

        await RoundDeadlineFutureCall().handle(
          session,
          RoundDeadline(
            roomId: roomId,
            roundNumber: 1,
            phase: 'answering',
          ),
        );
        expect((await roomRow(roomId)).version, versionAtStart + 1);
        final view = await RoomService().viewFor(
          session,
          roomId,
          'host-1',
        );
        expect(view!.phase, 'review');
      });

      test('then leaving the room cancels its timer', () async {
        final roomId = await createStartedRoom();
        expect(await timerEntry(roomId), isNotNull);

        await rooms.leaveRoom(session, userId: 'host-1', roomId: roomId);

        expect(await timerEntry(roomId), isNull);
        expect(await Room.db.findById(session, roomId), isNull);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
