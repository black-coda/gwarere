import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/lobby/bloc/room_bloc.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/og/view/og_game_screen.dart';
import 'package:gwarere/ui/g_text_field.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import 'support/fakes.dart';

class _Game {
  _Game({required this.rooms, required this.watch, required this.roomBloc});

  final FakeRoomRepository rooms;
  final StreamController<RoomView> watch;
  final RoomBloc roomBloc;
}

Future<_Game> _pumpGame(
  WidgetTester tester, {
  required RoomView initial,
  FakeRoomRepository? rooms,
  StreamController<RoomView>? watch,
  String userId = 'user-1',
  String character = 'ada',
  double textScale = 1,
  Size size = const Size(430, 1000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final stream = watch ?? StreamController<RoomView>();
  addTearDown(() => unawaited(stream.close()));
  final repository = rooms ?? FakeRoomRepository(watchStreams: [stream.stream]);
  final roomBloc = RoomBloc(
    repository: repository,
    initialReconnectDelay: const Duration(milliseconds: 5),
    maxReconnectDelay: const Duration(milliseconds: 20),
  );
  addTearDown(() => unawaited(roomBloc.close()));

  await tester.pumpWidget(
    MaterialApp(
      theme: gwarereLight(),
      localizationsDelegates: wobboLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: true,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: RepositoryProvider<RoomRepository>.value(
        value: repository,
        child: BlocProvider<RoomBloc>.value(
          value: roomBloc,
          child: OgGameScreen(
            roomId: 7,
            currentUserId: userId,
            currentCharacter: character,
          ),
        ),
      ),
    ),
  );

  roomBloc.add(
    RoomCreateRequested(
      name: 'Ada',
      gameId: 'og',
      duplicatePoints: 5,
      character: character,
    ),
  );
  for (var i = 0; i < 3; i++) {
    await tester.pump();
  }
  stream.add(initial);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  expect(roomBloc.state, isA<RoomLive>());
  return _Game(rooms: repository, watch: stream, roomBloc: roomBloc);
}

Future<void> _push(WidgetTester tester, _Game game, RoomView view) async {
  game.watch.add(view);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 30));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
}

/// Taps a wobbo WorkButton and waits out its 0.35 s wind-up.
Future<void> _tapWork(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Finder _field(String name) => find.descendant(
  of: find.byKey(ValueKey('answer-$name')),
  matching: find.byType(TextField),
);

Future<void> _type(WidgetTester tester, String name, String text) async {
  await tester.enterText(_field(name), text);
  await tester.pump();
}

void main() {
  setUpAll(loadGameCharacters);

  final me = player(
    userId: 'user-1',
    name: 'Ada',
    character: 'ada',
    isHost: true,
  );
  final guest = player(userId: 'guest-1', name: 'Tobi', character: 'kofi');

  List<OgAnswerView> board({OgGrade grade = OgGrade.ungraded}) => [
    for (final author in ['user-1', 'guest-1'])
      for (final category in NpatCategory.values)
        ogAnswer(
          authorId: author,
          category: category,
          text: 'A${category.name}',
          grade: grade,
        ),
  ];

  testWidgets('the master picks a letter and the used ones go grey', (
    tester,
  ) async {
    final view = ogRoomView(
      players: [me, guest],
      view: ogView(
        phase: OgPhase.picking,
        letter: null,
        masterId: 'user-1',
        usedLetters: const ['A', 'B'],
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('ROOM ABCD'), findsOneWidget);
    expect(find.text('Round 1 of 26'), findsOneWidget);
    expect(find.text('You are the master this round'), findsOneWidget);
    expect(find.text('24 letters left'), findsOneWidget);
    expect(find.byKey(const ValueKey('letter-C')), findsOneWidget);

    // A letter the game has already used is not offered again.
    await _tap(tester, find.byKey(const ValueKey('letter-A')));
    expect(game.rooms.actionCalls, isEmpty);

    await _tap(tester, find.byKey(const ValueKey('letter-C')));

    expect(game.rooms.actionCalls, hasLength(1));
    final sent = game.rooms.actionCalls.single.action as PickLetter;
    expect(sent.letter, 'C');
  });

  testWidgets('everyone else waits on the master with the used letters up', (
    tester,
  ) async {
    final view = ogRoomView(
      players: [me, guest],
      view: ogView(
        phase: OgPhase.picking,
        letter: null,
        masterId: 'guest-1',
        usedLetters: const ['A', 'B'],
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('Waiting for Tobi'), findsOneWidget);
    expect(find.byKey(const ValueKey('master-guest-1')), findsOneWidget);
    expect(find.byType(TypingDots), findsOneWidget);
    expect(find.text('Used so far'), findsOneWidget);
    expect(find.text('A'), findsWidgets);
    expect(find.byKey(const ValueKey('letter-C')), findsNothing);
    expect(game.rooms.actionCalls, isEmpty);
  });

  testWidgets('answers validate against the letter, then send and wait', (
    tester,
  ) async {
    final view = ogRoomView(
      players: [me, guest],
      view: ogView(letter: 'A', donePlayerIds: const ['guest-1']),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.byType(GTextField), findsNWidgets(4));
    expect(find.text('Answers start with A'), findsOneWidget);
    expect(
      find.text(
        '1 of 2 sent · you can change an answer until the '
        'master sends theirs — after that your draft goes up as typed.',
      ),
      findsOneWidget,
    );

    await _type(tester, 'nameEntry', 'Bob');
    await _tapWork(tester, find.byKey(const ValueKey('submit-answers-button')));
    expect(find.text('Must start with A.'), findsOneWidget);
    expect(game.rooms.actionCalls, isEmpty);
    // Let the failed WorkButton settle back before trying again.
    await tester.pump(const Duration(milliseconds: 1900));

    await _type(tester, 'nameEntry', '  Ada  Lovelace ');
    await _type(tester, 'place', 'Atlantis');
    await _type(tester, 'animal', 'Ant');
    await _type(tester, 'thing', 'Apple');
    await _tapWork(tester, find.byKey(const ValueKey('submit-answers-button')));

    expect(game.rooms.actionCalls, hasLength(1));
    final sent = game.rooms.actionCalls.single.action as SubmitAnswers;
    expect(sent.name, 'Ada Lovelace');
    expect(sent.place, 'Atlantis');
    expect(sent.animal, 'Ant');
    expect(sent.thing, 'Apple');

    expect(find.text('Answers sent'), findsOneWidget);
    expect(find.byType(TypingDots), findsOneWidget);
    expect(find.byKey(const ValueKey('waiting-user-1')), findsOneWidget);
  });

  testWidgets('a draft nobody sent goes up when the master locks the round', (
    tester,
  ) async {
    final view = ogRoomView(
      players: [me, guest],
      view: ogView(letter: 'A', masterId: 'guest-1'),
    );
    final game = await _pumpGame(tester, initial: view);

    await _type(tester, 'nameEntry', 'Ada Lovelace');
    await _type(tester, 'place', '  Atlantis ');
    await _type(tester, 'animal', 'Ant');
    // The Thing is still being typed when the master sends theirs.
    expect(game.rooms.actionCalls, isEmpty);

    await _push(
      tester,
      game,
      ogRoomView(
        players: [me, guest],
        view: ogView(
          phase: OgPhase.grading,
          letter: 'A',
          masterId: 'guest-1',
          answers: board(),
          donePlayerIds: const ['guest-1'],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(game.rooms.actionCalls, hasLength(1));
    final sent = game.rooms.actionCalls.single.action as SubmitAnswers;
    expect(sent.name, 'Ada Lovelace');
    expect(sent.place, 'Atlantis');
    expect(sent.animal, 'Ant');
    expect(sent.thing, '');
  });

  testWidgets('a field that never validated goes out blank, the rest stands', (
    tester,
  ) async {
    final view = ogRoomView(
      players: [me, guest],
      view: ogView(letter: 'A', masterId: 'guest-1'),
    );
    final game = await _pumpGame(tester, initial: view);

    // 'Bob' does not start with A, so the server would refuse it.
    await _type(tester, 'nameEntry', 'Bob');
    await _type(tester, 'place', 'Atlantis');

    await _push(
      tester,
      game,
      ogRoomView(
        players: [me, guest],
        view: ogView(
          phase: OgPhase.grading,
          letter: 'A',
          masterId: 'guest-1',
          answers: board(),
          donePlayerIds: const ['guest-1'],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(game.rooms.actionCalls, hasLength(1));
    final sent = game.rooms.actionCalls.single.action as SubmitAnswers;
    expect(sent.name, '');
    expect(sent.place, 'Atlantis');
    expect(sent.animal, '');
    expect(sent.thing, '');
  });

  testWidgets('an empty draft stays off the board when the round locks', (
    tester,
  ) async {
    final view = ogRoomView(
      players: [me, guest],
      view: ogView(letter: 'A', masterId: 'guest-1'),
    );
    final game = await _pumpGame(tester, initial: view);

    await _push(
      tester,
      game,
      ogRoomView(
        players: [me, guest],
        view: ogView(
          phase: OgPhase.grading,
          letter: 'A',
          masterId: 'guest-1',
          answers: board(),
          donePlayerIds: const ['guest-1'],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(game.rooms.actionCalls, isEmpty);
  });

  testWidgets('the master grades every card and closes the board', (
    tester,
  ) async {
    final answers = board();
    final view = ogRoomView(
      players: [me, guest],
      view: ogView(
        phase: OgPhase.grading,
        answers: answers,
        donePlayerIds: const ['user-1', 'guest-1'],
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('You are grading'), findsOneWidget);
    expect(find.text('0 of 8 decided'), findsOneWidget);
    expect(find.text('8 left'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('reject-guest-1-thing')),
      findsOneWidget,
    );

    // Finishing before the board is decided does nothing.
    await _tapWork(tester, find.byKey(const ValueKey('finish-grading-button')));
    expect(game.rooms.actionCalls, isEmpty);
    expect(find.textContaining('Grade every answer first'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('reject-guest-1-thing')));
    expect(game.rooms.actionCalls, hasLength(1));
    final reject = game.rooms.actionCalls.single.action as GradeAnswer;
    expect(reject.authorId, 'guest-1');
    expect(reject.category, NpatCategory.thing);
    expect(reject.reject, isTrue);

    // The board the server sends back decides the rest.
    await _push(
      tester,
      game,
      ogRoomView(
        players: [me, guest],
        view: ogView(
          phase: OgPhase.grading,
          answers: [
            for (final answer in answers)
              ogAnswer(
                authorId: answer.authorId,
                category: answer.category,
                text: answer.text,
                grade:
                    answer.authorId == 'guest-1' &&
                        answer.category == NpatCategory.thing
                    ? OgGrade.rejected
                    : OgGrade.kept,
              ),
          ],
          donePlayerIds: const ['user-1', 'guest-1'],
        ),
      ),
    );
    expect(find.text('8 of 8 decided'), findsOneWidget);
    expect(
      find.textContaining('every decision as you make it'),
      findsOneWidget,
    );

    await _tapWork(tester, find.byKey(const ValueKey('finish-grading-button')));
    expect(game.rooms.actionCalls, hasLength(2));
    expect(
      game.rooms.actionCalls.last.action,
      isA<FinishGrading>(),
    );
  });

  testWidgets('a guest watches the board without the master controls', (
    tester,
  ) async {
    final view = ogRoomView(
      players: [me, guest],
      view: ogView(
        phase: OgPhase.grading,
        masterId: 'guest-1',
        answers: board(),
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('Tobi is grading'), findsOneWidget);
    expect(find.byKey(const ValueKey('finish-grading-button')), findsNothing);
    expect(find.byKey(const ValueKey('reject-user-1-thing')), findsNothing);
    expect(find.byType(TypingDots), findsOneWidget);
    expect(game.rooms.actionCalls, isEmpty);
  });

  testWidgets('results show the round points and the host starts the next '
      'round', (tester) async {
    final view = ogRoomView(
      players: [
        player(
          userId: 'user-1',
          name: 'Ada',
          character: 'ada',
          score: 40,
          isHost: true,
        ),
        player(userId: 'guest-1', name: 'Tobi', character: 'kofi', score: 30),
      ],
      view: ogView(
        phase: OgPhase.results,
        roundPoints: const {'user-1': 40, 'guest-1': 30},
        answers: board(grade: OgGrade.kept),
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('Round 1 results'), findsOneWidget);
    expect(find.text('You are 1st · 40 points'), findsOneWidget);
    expect(find.byKey(const ValueKey('score-column-user-1')), findsOneWidget);

    await _tapWork(tester, find.byKey(const ValueKey('next-round-button')));
    expect(game.rooms.nextRoundCalls, [7]);
  });

  testWidgets('the host can call it early and the winners say how far it '
      'got', (tester) async {
    final players = [
      player(
        userId: 'user-1',
        name: 'Ada',
        character: 'ada',
        score: 40,
        isHost: true,
      ),
      player(userId: 'guest-1', name: 'Tobi', character: 'kofi', score: 30),
    ];
    final view = ogRoomView(
      players: players,
      view: ogView(
        phase: OgPhase.results,
        roundNumber: 3,
        roundPoints: const {'user-1': 40, 'guest-1': 30},
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    final end = find.byKey(const ValueKey('end-game-button'));
    expect(end, findsOneWidget);
    // The character on it is sad to see the game go.
    expect(
      find.descendant(of: end, matching: find.byType(Sticker)),
      findsOneWidget,
    );

    await _tap(tester, end);
    expect(game.rooms.endGameCalls, [7]);
    expect(game.rooms.nextRoundCalls, isEmpty);

    // The room closes and the table becomes final.
    await _push(
      tester,
      game,
      ogRoomView(
        status: RoomStatus.finished,
        players: players,
        view: ogView(
          phase: OgPhase.results,
          roundNumber: 3,
          roundPoints: const {'user-1': 40, 'guest-1': 30},
        ),
      ),
    );
    expect(find.byKey(const ValueKey('winners-view')), findsOneWidget);
    expect(find.text('Game over · after 3 letters'), findsOneWidget);
  });

  testWidgets('a player who is not the host only waits for the next round', (
    tester,
  ) async {
    final view = ogRoomView(
      hostId: 'guest-1',
      players: [me, guest],
      view: ogView(
        phase: OgPhase.results,
        roundNumber: 3,
        masterId: 'guest-1',
        roundPoints: const {'user-1': 40, 'guest-1': 30},
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.byKey(const ValueKey('end-game-button')), findsNothing);
    expect(find.byKey(const ValueKey('next-round-button')), findsNothing);
    expect(
      find.text('Waiting for Tobi to start the next round.'),
      findsOneWidget,
    );
    expect(game.rooms.endGameCalls, isEmpty);
  });

  testWidgets('the last letter ends the game on the winners screen', (
    tester,
  ) async {
    final view = ogRoomView(
      status: RoomStatus.finished,
      players: [
        player(
          userId: 'user-1',
          name: 'Ada',
          character: 'ada',
          score: 40,
          isHost: true,
        ),
        player(userId: 'guest-1', name: 'Tobi', character: 'kofi', score: 30),
      ],
      view: ogView(
        phase: OgPhase.results,
        roundNumber: 26,
        roundPoints: const {'user-1': 40, 'guest-1': 30},
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.byKey(const ValueKey('winners-view')), findsOneWidget);
    expect(find.text('Game over · 26 letters'), findsOneWidget);
    expect(find.text('You win!'), findsOneWidget);
    expect(find.byKey(const ValueKey('winners-leave-button')), findsOneWidget);
    expect(game.rooms.actionCalls, isEmpty);
  });
}
