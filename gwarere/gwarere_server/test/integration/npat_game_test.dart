import 'dart:async';

import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:gwarere_server/src/rooms/room_service.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given the NPAT game endpoints',
    (sessionBuilder, endpoints) {
      TestSessionBuilder asUser(String userId) => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(userId, {}),
      );

      final host = asUser('host-1');
      final guest = asUser('guest-1');
      final outsider = asUser('outsider-1');

      Future<CreatedRoom> roomWithGuest({int duplicatePoints = 5}) async {
        final created = await endpoints.room.createRoom(
          host,
          'Ada',
          'npat',
          duplicatePoints,
          'ada',
        );
        await endpoints.room.joinRoom(guest, created.code, 'Tobi', 'kofi');
        return created;
      }

      final rooms = RoomService();

      Future<RoomView> viewOf(String userId, int roomId) async {
        final view = await rooms.viewFor(
          sessionBuilder.build(),
          roomId,
          userId,
        );
        expect(view, isNotNull);
        return view!;
      }

      NpatView npat(RoomView view) {
        expect(view.gameView, isA<NpatView>());
        return view.gameView! as NpatView;
      }

      SubmitAnswers hostAnswers(String letter) {
        return SubmitAnswers(
          name: '${letter}ada',
          place: '${letter}ccra',
          animal: '${letter}nt',
          thing: '${letter}pple',
        );
      }

      SubmitAnswers guestAnswers(String letter) {
        return SubmitAnswers(
          name: '${letter}tobi',
          place: '${letter}bidjan',
          animal: '${letter}pe',
          thing: '${letter}able',
        );
      }

      Matcher roomError(RoomErrorCode code, String message) {
        return isA<RoomException>()
            .having((e) => e.code, 'code', code)
            .having((e) => e.message, 'message', message);
      }

      Future<void> waitUntil(bool Function() condition) async {
        for (var i = 0; i < 200 && !condition(); i++) {
          await flushEventQueue();
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(condition(), isTrue, reason: 'condition was not met in time');
      }

      Future<void> playRound(
        int roomId,
        String letter, {
        required bool finishReview,
      }) async {
        await endpoints.room.act(host, roomId, hostAnswers(letter));
        await endpoints.room.act(guest, roomId, guestAnswers(letter));
        if (finishReview) {
          await endpoints.room.act(host, roomId, FinishReview());
          await endpoints.room.act(guest, roomId, FinishReview());
        }
      }

      setUp(() async {
        final session = sessionBuilder.build();
        await Round.db.deleteWhere(session, where: (t) => t.id > 0);
        await Player.db.deleteWhere(session, where: (t) => t.id > 0);
        await Room.db.deleteWhere(session, where: (t) => t.id > 0);
      });

      group('when starting a game', () {
        test('then the game needs two players', () async {
          final created = await endpoints.room.createRoom(
            host,
            'Ada',
            'npat',
            5,
            'ada',
          );

          await expectLater(
            endpoints.room.startGame(host, created.roomId),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'You need at least 2 players to start.',
              ),
            ),
          );
          final session = sessionBuilder.build();
          expect(await Round.db.count(session), 0);
          expect(
            (await Room.db.findById(session, created.roomId))?.status,
            RoomStatus.lobby,
          );
        });

        test('then only the host can start', () async {
          final created = await roomWithGuest();

          await expectLater(
            endpoints.room.startGame(guest, created.roomId),
            throwsA(
              roomError(
                RoomErrorCode.notAllowed,
                'Only the host can start the game.',
              ),
            ),
          );
          await expectLater(
            endpoints.room.startGame(outsider, created.roomId),
            throwsA(
              roomError(
                RoomErrorCode.notMember,
                'You are not in this room.',
              ),
            ),
          );
          expect(await Round.db.count(sessionBuilder.build()), 0);
        });

        test('then round one is saved with a letter and deadline', () async {
          final created = await roomWithGuest();
          final session = sessionBuilder.build();

          final startedAt = DateTime.now();
          await endpoints.room.startGame(host, created.roomId);
          final finishedAt = DateTime.now();

          final room = await Room.db.findById(session, created.roomId);
          expect(room?.status, RoomStatus.playing);
          expect(room?.version, 2);

          final rounds = await Round.db.find(session);
          expect(rounds, hasLength(1));
          final round = rounds.single;
          expect(round.roomId, created.roomId);
          expect(round.number, 1);
          expect(round.stateJson, isNotEmpty);
          expect(round.deadline, isNotNull);
          expect(
            round.deadline!.isBefore(
              startedAt.add(const Duration(seconds: 90)),
            ),
            isFalse,
          );
          expect(
            round.deadline!.isAfter(
              finishedAt.add(const Duration(seconds: 90)),
            ),
            isFalse,
          );

          final hostView = await viewOf('host-1', created.roomId);
          final guestView = await viewOf('guest-1', created.roomId);
          expect(hostView.status, RoomStatus.playing);
          expect(hostView.phase, 'answering');
          expect(hostView.roundNumber, 1);
          expect(hostView.secondsLeft, inInclusiveRange(1, 90));
          expect(hostView.version, 2);

          final hostGame = npat(hostView);
          final guestGame = npat(guestView);
          expect(hostGame.letter, hasLength(1));
          expect(hostGame.letter, guestGame.letter);
          expect(hostGame.roundNumber, 1);
          expect(hostGame.totalRounds, 5);
          expect(hostGame.phase, NpatPhase.answering);
          expect(hostGame.answers, isEmpty);
          expect(hostGame.ownAnswers, isNull);
          expect(hostGame.donePlayerIds, isEmpty);
          expect(hostGame.roundPoints, isEmpty);
          expect(hostGame.votesToReject, 1);

          await expectLater(
            endpoints.room.startGame(host, created.roomId),
            throwsA(
              roomError(
                RoomErrorCode.notAllowed,
                'The game has already started.',
              ),
            ),
          );
        });

        test('then watching players see the game begin', () async {
          final created = await roomWithGuest();
          final views = <RoomView>[];
          final subscription = endpoints.room
              .watchRoom(guest, created.roomId)
              .listen(views.add);
          await waitUntil(() => views.isNotEmpty);
          expect(views.last.status, RoomStatus.lobby);

          await endpoints.room.startGame(host, created.roomId);
          await waitUntil(
            () => views.length >= 2 && views.last.status == RoomStatus.playing,
          );
          await subscription.cancel();

          expect(views.last.phase, 'answering');
          expect(npat(views.last).phase, NpatPhase.answering);
          expect(views.last.version, 2);
        });
      });

      group('when acting in a game', () {
        test('then moves are refused before the game starts', () async {
          final created = await roomWithGuest();

          await expectLater(
            endpoints.room.act(host, created.roomId, hostAnswers('A')),
            throwsA(
              roomError(
                RoomErrorCode.notAllowed,
                'The game has not started yet.',
              ),
            ),
          );
          await expectLater(
            endpoints.room.nextRound(host, created.roomId),
            throwsA(
              roomError(
                RoomErrorCode.notAllowed,
                'The game has not started yet.',
              ),
            ),
          );
          await expectLater(
            endpoints.room.nextRound(guest, created.roomId),
            throwsA(
              roomError(
                RoomErrorCode.notAllowed,
                'Only the host can start the next round.',
              ),
            ),
          );
        });

        test('then a finished game cannot be restarted', () async {
          final created = await roomWithGuest();
          final session = sessionBuilder.build();
          final room = await Room.db.findById(session, created.roomId);
          await Room.db.updateRow(
            session,
            room!.copyWith(status: RoomStatus.finished),
          );

          await expectLater(
            endpoints.room.startGame(host, created.roomId),
            throwsA(
              roomError(RoomErrorCode.notAllowed, 'The game is over.'),
            ),
          );
        });

        test('then answers must be valid, in phase and from members', () async {
          final created = await roomWithGuest();
          await endpoints.room.startGame(host, created.roomId);
          final letter = npat(await viewOf('host-1', created.roomId)).letter;
          final wrongLetter = letter == 'A' ? 'B' : 'A';

          await expectLater(
            endpoints.room.act(
              outsider,
              created.roomId,
              hostAnswers(letter),
            ),
            throwsA(
              roomError(
                RoomErrorCode.notMember,
                'You are not in this room.',
              ),
            ),
          );
          await expectLater(
            endpoints.room.act(
              host,
              created.roomId,
              SubmitAnswers(
                name: '${wrongLetter}rong',
                place: '',
                animal: '',
                thing: '',
              ),
            ),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Answers must start with $letter.',
              ),
            ),
          );
          await expectLater(
            endpoints.room.act(
              host,
              created.roomId,
              SubmitAnswers(
                name: letter + ('a' * 40),
                place: '',
                animal: '',
                thing: '',
              ),
            ),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Keep each answer to 40 characters or fewer.',
              ),
            ),
          );
          await expectLater(
            endpoints.room.act(host, created.roomId, FinishReview()),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'There is no review to finish.',
              ),
            ),
          );
          await expectLater(
            endpoints.room.act(
              host,
              created.roomId,
              VoteAnswer(
                authorId: 'guest-1',
                category: NpatCategory.nameEntry,
                reject: true,
              ),
            ),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Voting is only open during review.',
              ),
            ),
          );
        });

        test('then answers stay hidden until everyone submits', () async {
          final created = await roomWithGuest();
          await endpoints.room.startGame(host, created.roomId);
          final letter = npat(await viewOf('host-1', created.roomId)).letter;

          await endpoints.room.act(host, created.roomId, hostAnswers(letter));

          final hostGame = npat(await viewOf('host-1', created.roomId));
          expect(hostGame.phase, NpatPhase.answering);
          expect(hostGame.ownAnswers?.name, '${letter}ada');
          expect(hostGame.answers, isEmpty);
          expect(hostGame.donePlayerIds, ['host-1']);

          final guestGame = npat(await viewOf('guest-1', created.roomId));
          expect(guestGame.phase, NpatPhase.answering);
          expect(guestGame.ownAnswers, isNull);
          expect(guestGame.answers, isEmpty);
          expect(guestGame.donePlayerIds, ['host-1']);

          await endpoints.room.act(guest, created.roomId, guestAnswers(letter));

          final reviewView = await viewOf('host-1', created.roomId);
          final reviewGame = npat(reviewView);
          expect(reviewView.phase, 'review');
          expect(reviewGame.phase, NpatPhase.review);
          expect(reviewGame.answers, hasLength(8));
          expect(reviewGame.ownAnswers, isNull);
          expect(reviewGame.donePlayerIds, isEmpty);
          expect(reviewGame.roundPoints, isEmpty);

          final savedRound = await Round.db.findFirstRow(
            sessionBuilder.build(),
            where: (t) => t.roomId.equals(created.roomId),
          );
          final secondsLeft = savedRound!.deadline!.difference(DateTime.now());
          expect(secondsLeft.inSeconds, inInclusiveRange(50, 60));
        });

        test('then review, votes and results score both players', () async {
          final created = await roomWithGuest();
          final session = sessionBuilder.build();
          await endpoints.room.startGame(host, created.roomId);
          final letter = npat(await viewOf('host-1', created.roomId)).letter;
          await playRound(created.roomId, letter, finishReview: false);

          await expectLater(
            endpoints.room.act(
              host,
              created.roomId,
              VoteAnswer(
                authorId: 'host-1',
                category: NpatCategory.nameEntry,
                reject: true,
              ),
            ),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'You cannot vote on your own answer.',
              ),
            ),
          );

          await endpoints.room.act(
            host,
            created.roomId,
            VoteAnswer(
              authorId: 'guest-1',
              category: NpatCategory.nameEntry,
              reject: true,
            ),
          );

          final guestGame = npat(await viewOf('guest-1', created.roomId));
          final rejected = guestGame.answers.firstWhere(
            (a) =>
                a.authorId == 'guest-1' && a.category == NpatCategory.nameEntry,
          );
          expect(rejected.text, '${letter}tobi');
          expect(rejected.status, NpatAnswerStatus.rejected);
          expect(rejected.rejectVotes, 1);
          expect(rejected.yourVote, isFalse);

          final hostGame = npat(await viewOf('host-1', created.roomId));
          final hostVoted = hostGame.answers.firstWhere(
            (a) =>
                a.authorId == 'guest-1' && a.category == NpatCategory.nameEntry,
          );
          expect(hostVoted.yourVote, isTrue);
          expect(hostGame.votesToReject, 1);

          // Scores are only awarded once review closes.
          expect(
            (await Player.db.find(session)).map((p) => p.score),
            everyElement(0),
          );

          await endpoints.room.act(host, created.roomId, FinishReview());
          final waitingGame = npat(await viewOf('guest-1', created.roomId));
          expect(waitingGame.phase, NpatPhase.review);
          expect(waitingGame.donePlayerIds, ['host-1']);

          await endpoints.room.act(guest, created.roomId, FinishReview());
          final resultsView = await viewOf('host-1', created.roomId);
          final resultsGame = npat(resultsView);
          expect(resultsView.phase, 'results');
          expect(resultsGame.phase, NpatPhase.results);
          expect(resultsGame.roundPoints, {'host-1': 40, 'guest-1': 30});

          final rejectedResult = resultsGame.answers.firstWhere(
            (a) =>
                a.authorId == 'guest-1' && a.category == NpatCategory.nameEntry,
          );
          expect(rejectedResult.status, NpatAnswerStatus.rejected);
          expect(rejectedResult.points, 0);
          final uniqueResult = resultsGame.answers.firstWhere(
            (a) =>
                a.authorId == 'host-1' && a.category == NpatCategory.nameEntry,
          );
          expect(uniqueResult.status, NpatAnswerStatus.unique);
          expect(uniqueResult.points, 10);

          expect(
            resultsView.players.map((p) => '${p.userId}:${p.score}'),
            ['host-1:40', 'guest-1:30'],
          );
          final players = await Player.db.find(session);
          expect(
            {for (final p in players) p.userId: p.score},
            {'host-1': 40, 'guest-1': 30},
          );

          final savedRound = await Round.db.findFirstRow(
            session,
            where: (t) => t.roomId.equals(created.roomId),
          );
          expect(savedRound!.deadline, isNull);

          final room = await Room.db.findById(session, created.roomId);
          expect(room?.status, RoomStatus.playing);

          await expectLater(
            endpoints.room.nextRound(guest, created.roomId),
            throwsA(
              roomError(
                RoomErrorCode.notAllowed,
                'Only the host can start the next round.',
              ),
            ),
          );
          await endpoints.room.nextRound(host, created.roomId);
          final nextView = await viewOf('host-1', created.roomId);
          final nextGame = npat(nextView);
          expect(nextView.phase, 'answering');
          expect(nextView.roundNumber, 2);
          expect(nextGame.letter, isNot(letter));
          expect(nextGame.answers, isEmpty);
          expect(nextGame.ownAnswers, isNull);
          expect(nextGame.donePlayerIds, isEmpty);
          expect(nextGame.roundPoints, isEmpty);
          expect(
            nextView.players.map((p) => '${p.userId}:${p.score}'),
            ['host-1:40', 'guest-1:30'],
          );
          expect(await Round.db.count(session), 2);

          await expectLater(
            endpoints.room.nextRound(host, created.roomId),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Finish the current round first.',
              ),
            ),
          );
        });

        test('then shared answers use the room duplicate points', () async {
          final created = await roomWithGuest(duplicatePoints: -5);
          final session = sessionBuilder.build();
          await endpoints.room.startGame(host, created.roomId);
          final letter = npat(await viewOf('host-1', created.roomId)).letter;

          await endpoints.room.act(
            host,
            created.roomId,
            SubmitAnswers(
              name: '${letter}same',
              place: '${letter}ccra',
              animal: '${letter}nt',
              thing: '${letter}pple',
            ),
          );
          await endpoints.room.act(
            guest,
            created.roomId,
            SubmitAnswers(
              name: '${letter}same',
              place: '${letter}bidjan',
              animal: '${letter}pe',
              thing: '${letter}able',
            ),
          );
          await endpoints.room.act(host, created.roomId, FinishReview());
          await endpoints.room.act(guest, created.roomId, FinishReview());

          final results = npat(await viewOf('host-1', created.roomId));
          expect(results.roundPoints, {'host-1': 25, 'guest-1': 25});
          final shared = results.answers.firstWhere(
            (a) =>
                a.authorId == 'host-1' && a.category == NpatCategory.nameEntry,
          );
          expect(shared.status, NpatAnswerStatus.shared);
          expect(shared.points, -5);

          final players = await Player.db.find(session);
          expect(
            {for (final p in players) p.userId: p.score},
            {'host-1': 25, 'guest-1': 25},
          );
        });
      });

      group('when playing a full game', () {
        test('then five rounds end the game with totals', () async {
          final created = await roomWithGuest();
          final session = sessionBuilder.build();
          await endpoints.room.startGame(host, created.roomId);

          final letters = <String>{};
          for (var round = 1; round <= 5; round++) {
            final before = await viewOf('host-1', created.roomId);
            final game = npat(before);
            expect(game.roundNumber, round);
            expect(game.phase, NpatPhase.answering);
            expect(letters.add(game.letter), isTrue, reason: 'letter reused');

            await playRound(
              created.roomId,
              game.letter,
              finishReview: true,
            );
            final results = await viewOf('guest-1', created.roomId);
            expect(results.phase, 'results');
            expect(
              results.status,
              round == 5 ? RoomStatus.finished : RoomStatus.playing,
            );
            expect(npat(results).roundPoints, {'host-1': 40, 'guest-1': 40});

            if (round < 5) {
              await endpoints.room.nextRound(host, created.roomId);
              final next = await viewOf('host-1', created.roomId);
              expect(next.roundNumber, round + 1);
              expect(next.phase, 'answering');
              expect(
                npat(next).letter,
                isNot(game.letter),
              );
            }
          }

          final finalView = await viewOf('host-1', created.roomId);
          expect(finalView.status, RoomStatus.finished);
          expect(finalView.phase, 'results');
          expect(
            finalView.players.map((p) => '${p.userId}:${p.score}'),
            ['host-1:200', 'guest-1:200'],
          );

          final room = await Room.db.findById(session, created.roomId);
          expect(room?.status, RoomStatus.finished);
          final players = await Player.db.find(session);
          expect(
            {for (final p in players) p.userId: p.score},
            {'host-1': 200, 'guest-1': 200},
          );
          expect(await Round.db.count(session), 5);

          await expectLater(
            endpoints.room.nextRound(host, created.roomId),
            throwsA(
              roomError(RoomErrorCode.notAllowed, 'The game is over.'),
            ),
          );
          await expectLater(
            endpoints.room.act(host, created.roomId, hostAnswers('A')),
            throwsA(
              roomError(RoomErrorCode.notAllowed, 'The game is over.'),
            ),
          );
          await expectLater(
            endpoints.room.startGame(host, created.roomId),
            throwsA(
              roomError(RoomErrorCode.notAllowed, 'The game is over.'),
            ),
          );
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
