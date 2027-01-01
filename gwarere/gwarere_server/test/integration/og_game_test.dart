import 'dart:math';

import 'package:gwarere_server/src/games/game_registry.dart';
import 'package:gwarere_server/src/games/og/og_engine.dart';
import 'package:gwarere_server/src/games/og/og_rules.dart';
import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:gwarere_server/src/rooms/room_service.dart';
import 'package:serverpod/protocol.dart' show FutureCallEntry;
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given an I call on (O.G) room',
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

      Future<OgView> gameView(int roomId, String userId) async {
        final view = await rooms.viewFor(session, roomId, userId);
        expect(view, isNotNull);
        return view!.gameView! as OgView;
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
          gameId: 'og',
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

      SubmitAnswers answersFor(String userId, String letter) {
        final host = userId == 'host-1';
        return SubmitAnswers(
          name: '$letter${host ? 'ada' : 'tobi'}',
          place: '$letter${host ? 'ccra' : 'bidjan'}',
          animal: '$letter${host ? 'nt' : 'pe'}',
          thing: '$letter${host ? 'pple' : 'able'}',
        );
      }

      /// The master picks [letter], both players write, and the master's
      /// own submit locks the round into the grading board.
      Future<int> lockIntoGrading(String letter) async {
        final roomId = await createStartedRoom();
        await rooms.act(
          session,
          userId: 'host-1',
          roomId: roomId,
          action: PickLetter(letter: letter),
        );
        await rooms.act(
          session,
          userId: 'guest-1',
          roomId: roomId,
          action: answersFor('guest-1', letter),
        );
        await rooms.act(
          session,
          userId: 'host-1',
          roomId: roomId,
          action: answersFor('host-1', letter),
        );
        expect((await gameView(roomId, 'host-1')).phase, OgPhase.grading);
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
          games: GameRegistry([
            OgEngine(random: Random(5)),
          ]),
        );
      });

      test(
        'then the master picks the letter and their submit is the clock',
        () async {
          final roomId = await createStartedRoom();

          // The picking grace is scheduled the moment the game starts.
          var entry = await timerEntry(roomId);
          expect(entry, isNotNull);
          expect(entry!.time.toUtc(), now.add(const Duration(seconds: 90)));
          expect(entry.serializedObject, contains('"phase":"picking"'));

          var view = await gameView(roomId, 'host-1');
          expect(view.phase, OgPhase.picking);
          expect(view.masterId, 'host-1');
          expect(view.letter, isNull);
          expect((await roomView(roomId)).secondsLeft, 90);

          await expectLater(
            rooms.act(
              session,
              userId: 'guest-1',
              roomId: roomId,
              action: PickLetter(letter: 'A'),
            ),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Only the master picks the letter.',
              ),
            ),
          );

          // Picking the letter opens answering with no timer at all: the
          // master is the clock now.
          now = now.add(const Duration(seconds: 40));
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: PickLetter(letter: 'A'),
          );
          expect(await timerEntry(roomId), isNull);
          view = await gameView(roomId, 'guest-1');
          expect(view.phase, OgPhase.answering);
          expect(view.letter, 'A');
          expect((await roomView(roomId)).secondsLeft, isNull);

          await rooms.act(
            session,
            userId: 'guest-1',
            roomId: roomId,
            action: answersFor('guest-1', 'A'),
          );
          // The master's own submit locks every draft and starts the grace.
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: answersFor('host-1', 'A'),
          );

          view = await gameView(roomId, 'guest-1');
          expect(view.phase, OgPhase.grading);
          entry = await timerEntry(roomId);
          expect(entry, isNotNull);
          expect(entry!.time.toUtc(), now.add(const Duration(seconds: 90)));
          expect(entry.serializedObject, contains('"phase":"grading"'));

          // The board is live for everyone, with nothing graded yet.
          expect(view.answers, hasLength(8));
          expect(
            view.answers.every((answer) => answer.grade == OgGrade.ungraded),
            isTrue,
          );

          // Every decision the master makes restarts the grace, so an active
          // master is never raced while an absent one still is.
          now = now.add(const Duration(seconds: 60));
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: GradeAnswer(
              authorId: 'host-1',
              category: NpatCategory.nameEntry,
              reject: false,
            ),
          );
          entry = await timerEntry(roomId);
          expect(entry!.time.toUtc(), now.add(const Duration(seconds: 90)));

          // A silent master is decided for: the round still scores.
          now = now.add(const Duration(seconds: 90));
          await rooms.handleDeadline(
            session,
            RoundDeadline(roomId: roomId, roundNumber: 1, phase: 'grading'),
          );

          view = await gameView(roomId, 'host-1');
          expect(view.phase, OgPhase.results);
          expect(view.roundPoints, {'host-1': 40, 'guest-1': 40});
          expect(await scores(roomId), {'host-1': 40, 'guest-1': 40});
          expect(await timerEntry(roomId), isNull);
        },
      );

      test(
        'then the master may finish grading to score the round early',
        () async {
          final roomId = await lockIntoGrading('A');

          // Finishing before every answer is graded is refused with the
          // card that is missing.
          await expectLater(
            rooms.act(
              session,
              userId: 'host-1',
              roomId: roomId,
              action: FinishGrading(),
            ),
            throwsA(
              isA<RoomException>().having(
                (e) => e.message,
                'message',
                startsWith('Grade every answer before finishing'),
              ),
            ),
          );
          await expectLater(
            rooms.act(
              session,
              userId: 'guest-1',
              roomId: roomId,
              action: FinishGrading(),
            ),
            throwsA(
              roomError(RoomErrorCode.invalidInput, 'Only the master grades.'),
            ),
          );

          // The master grades every card, rejecting one of the guest's.
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: GradeAnswer(
              authorId: 'guest-1',
              category: NpatCategory.thing,
              reject: true,
            ),
          );
          for (final category in NpatCategory.values) {
            await rooms.act(
              session,
              userId: 'host-1',
              roomId: roomId,
              action: GradeAnswer(
                authorId: 'host-1',
                category: category,
                reject: false,
              ),
            );
            // The guest's `thing` was rejected above; every other card on
            // the board still needs a decision.
            if (category == NpatCategory.thing) continue;
            await rooms.act(
              session,
              userId: 'host-1',
              roomId: roomId,
              action: GradeAnswer(
                authorId: 'guest-1',
                category: category,
                reject: false,
              ),
            );
          }
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: FinishGrading(),
          );

          final view = await gameView(roomId, 'guest-1');
          expect(view.phase, OgPhase.results);
          // Three unique answers each plus the host's fourth, while the
          // guest's rejected `Able` scores nothing.
          expect(view.roundPoints, {'host-1': 40, 'guest-1': 30});
          expect(await scores(roomId), {'host-1': 40, 'guest-1': 30});
          expect(await timerEntry(roomId), isNull);

          // The host moves the room on: round two is mastered by the guest.
          now = now.add(const Duration(seconds: 5));
          await rooms.nextRound(session, userId: 'host-1', roomId: roomId);
          final next = await gameView(roomId, 'guest-1');
          expect(next.phase, OgPhase.picking);
          expect(next.roundNumber, 2);
          expect(next.masterId, 'guest-1');
          final entry = await timerEntry(roomId);
          expect(entry!.time.toUtc(), now.add(const Duration(seconds: 90)));
          expect(entry.serializedObject, contains('"roundNumber":2'));
        },
      );

      test(
        'then a draft that never went up still lands during grading',
        () async {
          final roomId = await createStartedRoom();
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: PickLetter(letter: 'C'),
          );
          // The master locks the round while the guest is still typing.
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: answersFor('host-1', 'C'),
          );
          var view = await gameView(roomId, 'guest-1');
          expect(view.phase, OgPhase.grading);
          expect(view.ownAnswers, isNull);
          expect(
            [
              for (final answer in view.answers)
                if (answer.authorId == 'guest-1') answer.text,
            ],
            ['', '', '', ''],
          );

          // The guest's typed draft goes up while the board is open...
          await rooms.act(
            session,
            userId: 'guest-1',
            roomId: roomId,
            action: answersFor('guest-1', 'C'),
          );
          view = await gameView(roomId, 'host-1');
          expect(view.phase, OgPhase.grading);
          expect(view.donePlayerIds, containsAll(['host-1', 'guest-1']));
          expect(
            [
              for (final answer in view.answers)
                if (answer.authorId == 'guest-1' &&
                    answer.category == NpatCategory.thing)
                  answer.text,
            ],
            ['Cable'],
          );

          // ...while a player who already sent cannot change theirs.
          await expectLater(
            rooms.act(
              session,
              userId: 'host-1',
              roomId: roomId,
              action: answersFor('host-1', 'C'),
            ),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Answers are closed for this round.',
              ),
            ),
          );

          // The late answers sit on the board and score like any other.
          for (final author in ['host-1', 'guest-1']) {
            for (final category in NpatCategory.values) {
              await rooms.act(
                session,
                userId: 'host-1',
                roomId: roomId,
                action: GradeAnswer(
                  authorId: author,
                  category: category,
                  reject: false,
                ),
              );
            }
          }
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: FinishGrading(),
          );
          expect(await scores(roomId), {'host-1': 40, 'guest-1': 40});
        },
      );

      test(
        'then only the host may end the game, and only between rounds',
        () async {
          final roomId = await lockIntoGrading('A');

          // A round in flight still has to be played out, and nobody but
          // the host gets a say in ending it.
          await expectLater(
            rooms.endGame(session, userId: 'host-1', roomId: roomId),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Finish the round first.',
              ),
            ),
          );
          await expectLater(
            rooms.endGame(session, userId: 'guest-1', roomId: roomId),
            throwsA(
              roomError(
                RoomErrorCode.notAllowed,
                'Only the host can end the game.',
              ),
            ),
          );

          for (final author in ['host-1', 'guest-1']) {
            for (final category in NpatCategory.values) {
              await rooms.act(
                session,
                userId: 'host-1',
                roomId: roomId,
                action: GradeAnswer(
                  authorId: author,
                  category: category,
                  reject: false,
                ),
              );
            }
          }
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: FinishGrading(),
          );
          expect(
            (await gameView(roomId, 'guest-1')).phase,
            OgPhase.results,
          );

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

          // The room closes with the scores so far, and stays closed.
          expect((await roomRow(roomId)).status, RoomStatus.finished);
          expect(await scores(roomId), {'host-1': 40, 'guest-1': 40});
          await expectLater(
            rooms.endGame(session, userId: 'host-1', roomId: roomId),
            throwsA(
              roomError(RoomErrorCode.notAllowed, 'The game is over.'),
            ),
          );
          await expectLater(
            rooms.nextRound(session, userId: 'host-1', roomId: roomId),
            throwsA(
              roomError(RoomErrorCode.notAllowed, 'The game is over.'),
            ),
          );
        },
      );

      test(
        'then a leaving master passes the role to the next player',
        () async {
          final roomId = await lockIntoGrading('A');
          for (final category in NpatCategory.values) {
            await rooms.act(
              session,
              userId: 'host-1',
              roomId: roomId,
              action: GradeAnswer(
                authorId: 'host-1',
                category: category,
                reject: false,
              ),
            );
            await rooms.act(
              session,
              userId: 'host-1',
              roomId: roomId,
              action: GradeAnswer(
                authorId: 'guest-1',
                category: category,
                reject: false,
              ),
            );
          }
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: FinishGrading(),
          );
          await rooms.nextRound(session, userId: 'host-1', roomId: roomId);
          expect(
            (await gameView(roomId, 'guest-1')).masterId,
            'guest-1',
          );

          // The master of the round walks out: the role passes to the next
          // player in line and the grace is theirs from scratch.
          await rooms.leaveRoom(session, userId: 'guest-1', roomId: roomId);

          final view = await gameView(roomId, 'host-1');
          expect(view.masterId, 'host-1');
          expect(view.phase, OgPhase.picking);
          final entry = await timerEntry(roomId);
          expect(entry, isNotNull);
          expect(entry!.time.toUtc(), now.add(const Duration(seconds: 90)));

          // The new master can pick the letter and the round goes on.
          await rooms.act(
            session,
            userId: 'host-1',
            roomId: roomId,
            action: PickLetter(letter: 'B'),
          );
          final answering = await gameView(roomId, 'host-1');
          expect(answering.phase, OgPhase.answering);
          expect(answering.letter, 'B');
          expect(await timerEntry(roomId), isNull);
        },
      );

      test(
        'then the picking grace picks a letter for a silent master',
        () async {
          final roomId = await createStartedRoom();
          final versionAtStart = (await roomRow(roomId)).version;

          // A deadline for another phase or round changes nothing.
          await rooms.handleDeadline(
            session,
            RoundDeadline(roomId: roomId, roundNumber: 1, phase: 'grading'),
          );
          expect((await roomRow(roomId)).version, versionAtStart);

          // The master never came back: the room takes a letter and moves.
          await rooms.handleDeadline(
            session,
            RoundDeadline(roomId: roomId, roundNumber: 1, phase: 'picking'),
          );
          final view = await gameView(roomId, 'guest-1');
          expect(view.phase, OgPhase.answering);
          expect(OgRules.letters, contains(view.letter));
          expect(await timerEntry(roomId), isNull);

          // The late picking call cannot re-pick once the round has moved.
          final versionAfterPick = (await roomRow(roomId)).version;
          await rooms.handleDeadline(
            session,
            RoundDeadline(roomId: roomId, roundNumber: 1, phase: 'picking'),
          );
          expect((await roomRow(roomId)).version, versionAfterPick);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
