import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/game_audio.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/lobby/bloc/room_bloc.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/npat/view/npat_game_screen.dart';
import 'package:gwarere/ui/answer_card.dart';
import 'package:gwarere/ui/g_text_field.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:gwarere/ui/score_column.dart';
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
          child: NpatGameScreen(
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
      gameId: 'npat',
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

/// Taps a sticker dialog choice and waits out its 340 ms exit animation.
Future<void> _tapDialog(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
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

Finder _sticker(String name) => find.byWidgetPredicate(
  (widget) => widget is Sticker && widget.name == name,
);

bool _hasMood(WidgetTester tester, CharacterMood mood) => tester
    .widgetList<GameCharacter>(find.byType(GameCharacter))
    .any((character) => character.mood == mood);

Future<void> _settle(WidgetTester tester, Duration total) async {
  const step = Duration(milliseconds: 100);
  var elapsed = Duration.zero;
  while (elapsed < total) {
    await tester.pump(step);
    elapsed += step;
  }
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

  testWidgets('letter flips to answers, validates, submits and waits', (
    tester,
  ) async {
    final view = npatRoomView(
      players: [me, guest],
      view: npatView(letter: 'A'),
      secondsLeft: 60,
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.byKey(const ValueKey('letter-tile')), findsOneWidget);
    expect(find.text('ROOM ABCD'), findsOneWidget);
    expect(find.text('Round 1 of 5'), findsOneWidget);
    expect(find.byKey(const ValueKey('mute-button')), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('mute-button')));
    expect(find.byTooltip('Unmute sound'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('mute-button')));
    expect(find.byTooltip('Mute sound'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('letter-tile')));
    expect(find.text('ALL START WITH A'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('start-writing-button')));
    expect(find.byType(GTextField), findsNWidgets(4));
    expect(find.text('Answers start with A'), findsOneWidget);
    expect(find.byKey(const ValueKey('answer-timer')), findsOneWidget);
    expect(find.byKey(const ValueKey('mute-button')), findsOneWidget);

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
    expect(find.text('Finished'), findsOneWidget);
    expect(find.byKey(const ValueKey('mute-button')), findsOneWidget);
  });

  testWidgets('keyboard Next walks the fields and Done submits', (
    tester,
  ) async {
    final view = npatRoomView(
      players: [me, guest],
      view: npatView(letter: 'A'),
      secondsLeft: 60,
    );
    final game = await _pumpGame(tester, initial: view);
    await _tap(tester, find.byKey(const ValueKey('start-writing-button')));

    final nameField = tester.widget<TextField>(_field('nameEntry'));
    await tester.pump();
    expect(nameField.focusNode?.hasFocus, isTrue);

    await _type(tester, 'nameEntry', 'Ada');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(
      tester.widget<TextField>(_field('place')).focusNode?.hasFocus,
      isTrue,
    );

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(
      tester.widget<TextField>(_field('animal')).focusNode?.hasFocus,
      isTrue,
    );

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(
      tester.widget<TextField>(_field('thing')).focusNode?.hasFocus,
      isTrue,
    );

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(game.rooms.actionCalls, hasLength(1));
    final sent = game.rooms.actionCalls.single.action as SubmitAnswers;
    expect(sent.name, 'Ada');
    expect(sent.place, '');
    expect(sent.animal, '');
    expect(sent.thing, '');
  });

  testWidgets('time ending auto-sends valid answers and blanks bad ones', (
    tester,
  ) async {
    final view = npatRoomView(
      players: [me, guest],
      view: npatView(letter: 'A'),
      secondsLeft: 2,
    );
    final game = await _pumpGame(tester, initial: view);
    await _tap(tester, find.byKey(const ValueKey('start-writing-button')));
    await _type(tester, 'nameEntry', 'Ant');
    await _type(tester, 'place', 'Bob');
    await _type(tester, 'animal', 'Ape');
    expect(game.rooms.actionCalls, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(game.rooms.actionCalls, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 50));

    expect(game.rooms.actionCalls, hasLength(1));
    final sent = game.rooms.actionCalls.single.action as SubmitAnswers;
    expect(sent.name, 'Ant');
    expect(sent.place, '');
    expect(sent.animal, 'Ape');
    expect(sent.thing, '');
    expect(find.text('Answers sent'), findsOneWidget);
    expect(find.textContaining('Must start'), findsNothing);
  });

  testWidgets('review swipes, buttons, vote changes and finish review', (
    tester,
  ) async {
    final reviewView = npatRoomView(
      players: [me, guest],
      secondsLeft: 5,
      view: npatView(
        phase: NpatPhase.review,
        answers: [
          npatAnswer(
            authorId: 'user-1',
            category: NpatCategory.nameEntry,
            text: 'Ada',
          ),
          npatAnswer(
            authorId: 'guest-1',
            category: NpatCategory.place,
            text: 'Atlantis',
          ),
          npatAnswer(
            authorId: 'guest-1',
            category: NpatCategory.animal,
            text: 'Ant',
          ),
        ],
        votesToReject: 1,
      ),
    );
    final game = await _pumpGame(tester, initial: reviewView);

    expect(find.text('Your turn to judge'), findsOneWidget);
    expect(find.text('Answer 1 of 2'), findsOneWidget);
    expect(find.text('Atlantis'), findsOneWidget);
    expect(
      tester.widget<AnswerCard>(find.byType(AnswerCard)).authorCharacter,
      'kofi',
    );
    expect(_sticker('time_out'), findsOneWidget);
    expect(find.byKey(const ValueKey('mute-button')), findsOneWidget);

    await tester.drag(find.byType(AnswerCard), const Offset(-320, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.rooms.actionCalls, hasLength(1));
    final remove = game.rooms.actionCalls.single.action as VoteAnswer;
    expect(remove.authorId, 'guest-1');
    expect(remove.category, NpatCategory.place);
    expect(remove.reject, isTrue);
    expect(find.text('Answer 2 of 2'), findsOneWidget);
    expect(find.text('Ant'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('keep-answer-button')));
    expect(game.rooms.actionCalls, hasLength(2));
    final keep = game.rooms.actionCalls.last.action as VoteAnswer;
    expect(keep.category, NpatCategory.animal);
    expect(keep.reject, isFalse);
    expect(find.text('Review complete'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('review-again-button')));
    expect(find.text('Answer 1 of 2'), findsOneWidget);
    expect(
      tester.widget<AnswerCard>(find.byType(AnswerCard)).currentVote,
      isTrue,
    );

    await _tap(tester, find.byKey(const ValueKey('keep-answer-button')));
    expect(game.rooms.actionCalls, hasLength(3));
    expect((game.rooms.actionCalls[2].action as VoteAnswer).reject, isFalse);
    await _tap(tester, find.byKey(const ValueKey('keep-answer-button')));
    expect(game.rooms.actionCalls, hasLength(4));
    expect(find.text('Review complete'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('finish-review-button')));
    expect(game.rooms.actionCalls, hasLength(5));
    expect(game.rooms.actionCalls.last.action, isA<FinishReview>());

    await _push(
      tester,
      game,
      npatRoomView(
        players: [me, guest],
        secondsLeft: 20,
        version: 1,
        view: npatView(
          phase: NpatPhase.review,
          donePlayerIds: const ['user-1'],
          answers: [
            npatAnswer(
              authorId: 'guest-1',
              category: NpatCategory.place,
              text: 'Atlantis',
            ),
          ],
          votesToReject: 1,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('waiting-review')), findsOneWidget);
    expect(find.text('Review sent'), findsOneWidget);
    expect(
      find.text('Waiting for the others to finish judging.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed vote stays on the card, explains and can retry', (
    tester,
  ) async {
    final reviewView = npatRoomView(
      players: [me, guest],
      view: npatView(
        phase: NpatPhase.review,
        answers: [
          npatAnswer(
            authorId: 'guest-1',
            category: NpatCategory.place,
            text: 'Atlantis',
          ),
          npatAnswer(
            authorId: 'guest-1',
            category: NpatCategory.animal,
            text: 'Ant',
          ),
        ],
        votesToReject: 1,
      ),
      secondsLeft: 30,
    );
    final game = await _pumpGame(tester, initial: reviewView);
    game.rooms.actError = const RoomRejected('You already finished reviewing.');

    await _tap(tester, find.byKey(const ValueKey('remove-answer-button')));
    expect(find.text('You already finished reviewing.'), findsOneWidget);
    expect(find.text('Answer 1 of 2'), findsOneWidget);
    expect(game.rooms.actionCalls, hasLength(1));

    await _tap(tester, find.byTooltip('Dismiss'));
    expect(find.text('You already finished reviewing.'), findsNothing);

    game.rooms.actError = null;
    await _tap(tester, find.byKey(const ValueKey('keep-answer-button')));
    expect(find.text('Answer 2 of 2'), findsOneWidget);
    expect(game.rooms.actionCalls, hasLength(2));
  });

  testWidgets('results show growing columns, answer sheet and next round', (
    tester,
  ) async {
    final scoreMe = player(
      userId: 'user-1',
      name: 'Ada',
      character: 'leila',
      score: 35,
      isHost: true,
    );
    final scoreGuest = player(
      userId: 'guest-1',
      name: 'Tobi',
      character: 'kofi',
      score: 25,
    );
    final resultsView = npatRoomView(
      players: [scoreMe, scoreGuest],
      view: npatView(
        phase: NpatPhase.results,
        roundPoints: const {'user-1': 20, 'guest-1': 10},
        answers: [
          npatAnswer(
            authorId: 'user-1',
            category: NpatCategory.nameEntry,
            text: 'Ada',
            status: NpatAnswerStatus.unique,
            points: 10,
          ),
          npatAnswer(
            authorId: 'guest-1',
            category: NpatCategory.place,
            text: 'Atlantis',
            status: NpatAnswerStatus.shared,
            points: 5,
          ),
          npatAnswer(
            authorId: 'guest-1',
            category: NpatCategory.animal,
            text: 'Ant',
            status: NpatAnswerStatus.rejected,
            rejectVotes: 1,
            points: 0,
          ),
        ],
      ),
    );
    final game = await _pumpGame(
      tester,
      initial: resultsView,
      character: 'leila',
    );

    expect(find.text('Round 1 results'), findsOneWidget);
    expect(find.text('You are 1st · 35 points'), findsOneWidget);
    expect(find.byType(ScoreColumn), findsNWidgets(2));
    final meColumn = tester.widget<ScoreColumn>(
      find.byKey(const ValueKey('score-column-user-1')),
    );
    final guestColumn = tester.widget<ScoreColumn>(
      find.byKey(const ValueKey('score-column-guest-1')),
    );
    expect(meColumn.character, 'leila');
    expect(guestColumn.character, 'kofi');
    // Every bar starts at the same ground even though only one column has
    // the "You" tag and the columns have different point changes.
    final meBar = tester.getRect(
      find.byKey(const ValueKey('score-bar-user-1')),
    );
    final guestBar = tester.getRect(
      find.byKey(const ValueKey('score-bar-guest-1')),
    );
    expect(meBar.top, guestBar.top);
    expect(meBar.bottom, guestBar.bottom);
    final youTag = find.descendant(
      of: find.byKey(const ValueKey('score-column-user-1')),
      matching: find.text('You'),
    );
    expect(tester.getRect(youTag).bottom, lessThanOrEqualTo(meBar.top));
    expect(_sticker('crown'), findsOneWidget);
    expect(_sticker('trophy'), findsOneWidget);
    expect(find.byKey(const ValueKey('mute-button')), findsOneWidget);
    expect(find.text('Ada wins the round'), findsOneWidget);
    expect(_hasMood(tester, CharacterMood.happy), isTrue);

    await _tap(tester, find.byKey(const ValueKey('score-column-guest-1')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('answers-sheet-guest-1')), findsOneWidget);
    expect(find.text('Round 1 answers'), findsOneWidget);
    expect(find.text('Atlantis'), findsOneWidget);
    expect(find.text('+5'), findsOneWidget);
    expect(find.text('Shared'), findsOneWidget);
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('1 vote to remove'), findsOneWidget);
    Navigator.of(
      tester.element(find.byKey(const ValueKey('answers-sheet-guest-1'))),
    ).pop();
    await tester.pump(const Duration(milliseconds: 200));

    await _tap(tester, find.byKey(const ValueKey('recap-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Recap), findsOneWidget);
    final recap = tester.widget<Recap>(find.byType(Recap));
    expect(recap.pages.first.title, 'Round 1 leader');
    expect(recap.pages.first.number, 35);
    expect(recap.pages[1].title, 'Scores after round 1');
    expect(recap.pages[1].bars.map((bar) => bar.name), ['Ada', 'Tobi']);
    expect(recap.pages[1].bars.map((bar) => bar.sticker), ['leila', 'kofi']);
    expect(recap.pages[2].title, 'Your round');
    expect(recap.pages[2].number, 20);
    Navigator.of(tester.element(find.byType(Recap))).pop();
    await tester.pump(const Duration(milliseconds: 200));

    await _tap(tester, find.byKey(const ValueKey('next-round-button')));
    expect(game.rooms.nextRoundCalls, [7]);

    // The host may also call it a day instead.
    final end = find.byKey(const ValueKey('end-game-button'));
    expect(end, findsOneWidget);
    await _tap(tester, end);
    expect(game.rooms.endGameCalls, [7]);
  });

  testWidgets('only the host can move from results to the next round', (
    tester,
  ) async {
    final resultsView = npatRoomView(
      players: [me, guest],
      version: 2,
      view: npatView(phase: NpatPhase.results),
    );
    final game = await _pumpGame(
      tester,
      initial: resultsView,
      userId: 'guest-1',
      character: 'tomiwa',
    );
    expect(
      find.text('Waiting for Ada to start the next round.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('next-round-button')), findsNothing);
    expect(find.byKey(const ValueKey('end-game-button')), findsNothing);
    expect(game.rooms.nextRoundCalls, isEmpty);
    expect(game.rooms.endGameCalls, isEmpty);
  });

  testWidgets('winners celebrate, open the recap and leave with a confirm', (
    tester,
  ) async {
    final scoreMe = player(
      userId: 'user-1',
      name: 'Ada',
      character: 'leila',
      score: 110,
      isHost: true,
    );
    final scoreGuest = player(
      userId: 'guest-1',
      name: 'Tobi',
      character: 'kofi',
      score: 90,
    );
    final winnersView = npatRoomView(
      status: RoomStatus.finished,
      version: 4,
      players: [scoreMe, scoreGuest],
      view: npatView(
        roundNumber: 5,
        phase: NpatPhase.results,
        letter: 'E',
        roundPoints: const {'user-1': 20, 'guest-1': 10},
        answers: [
          npatAnswer(
            authorId: 'user-1',
            category: NpatCategory.nameEntry,
            text: 'Eve',
            status: NpatAnswerStatus.unique,
            points: 10,
          ),
        ],
      ),
    );
    final game = await _pumpGame(
      tester,
      initial: winnersView,
      character: 'leila',
    );

    expect(find.byKey(const ValueKey('winners-view')), findsOneWidget);
    expect(find.text('Game over · 5 rounds'), findsOneWidget);
    expect(find.text('You win!'), findsOneWidget);
    expect(_sticker('crown'), findsOneWidget);
    expect(_sticker('trophy'), findsOneWidget);
    expect(_sticker('medal'), findsWidgets);
    expect(find.byKey(const ValueKey('mute-button')), findsOneWidget);
    expect(_hasMood(tester, CharacterMood.celebrate), isTrue);
    final guestCharacter = tester
        .widgetList<GameCharacter>(find.byType(GameCharacter))
        .any(
          (character) =>
              character.userId == 'guest-1' && character.character == 'kofi',
        );
    expect(guestCharacter, isTrue);
    expect(find.text('1st place'), findsOneWidget);
    expect(find.text('110 points'), findsOneWidget);
    expect(find.text('2nd place'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('show-recap-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Recap), findsOneWidget);
    final recap = tester.widget<Recap>(find.byType(Recap));
    expect(recap.pages.first.title, 'Ada wins');
    expect(recap.pages.first.number, 110);
    expect(recap.pages.first.state, Mood.laugh);
    expect(recap.pages[1].title, 'Final scores');
    expect(recap.pages[1].bars.map((bar) => bar.sticker), ['leila', 'kofi']);
    expect(recap.pages[2].title, 'Your game');
    expect(recap.pages[2].caption, 'You finished 1st of 2');
    Navigator.of(tester.element(find.byType(Recap))).pop();
    await tester.pump(const Duration(milliseconds: 200));

    await _tap(tester, find.byKey(const ValueKey('winners-leave-button')));
    expect(find.text('Leave the room?'), findsOneWidget);
    await _tapDialog(tester, find.text('Stay'));
    expect(game.rooms.leaveCalls, isEmpty);
    expect(find.byKey(const ValueKey('winners-view')), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('winners-leave-button')));
    await _tapDialog(tester, find.text('Leave'));
    expect(game.rooms.leaveCalls, [7]);
    expect(game.roomBloc.state, isA<RoomIdle>());
  });

  testWidgets('reconnect keeps the board asleep and resumes the timer', (
    tester,
  ) async {
    final first = StreamController<RoomView>();
    final second = StreamController<RoomView>();
    addTearDown(() => unawaited(second.close()));
    final rooms = FakeRoomRepository(
      watchStreams: [first.stream, second.stream],
    );
    final initial = npatRoomView(
      players: [me, guest],
      view: npatView(letter: 'A'),
      secondsLeft: 30,
    );
    final game = await _pumpGame(
      tester,
      initial: initial,
      rooms: rooms,
      watch: first,
    );
    await _tap(tester, find.byKey(const ValueKey('start-writing-button')));
    expect(_hasMood(tester, CharacterMood.thinking), isTrue);
    expect(tester.widget<TextField>(_field('nameEntry')).enabled, isTrue);

    first.addError(const RoomUnavailable());
    await first.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();

    expect(find.text('Reconnecting'), findsNWidgets(2));
    expect(_hasMood(tester, CharacterMood.asleep), isTrue);
    expect(tester.widget<TextField>(_field('nameEntry')).enabled, isFalse);
    expect(game.rooms.watchCalls, [7, 7]);

    second.add(
      npatRoomView(
        players: [me, guest],
        view: npatView(letter: 'A'),
        secondsLeft: 24,
        version: 1,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('24s'), findsOneWidget);
    expect(_hasMood(tester, CharacterMood.thinking), isTrue);
    expect(tester.widget<TextField>(_field('nameEntry')).enabled, isTrue);

    // The in-screen note clears at once; the floating banner lingers briefly.
    await _settle(tester, const Duration(seconds: 7));
    expect(find.text('Reconnecting'), findsNothing);
  });

  testWidgets('game audio follows the match, mute and the recap', (
    tester,
  ) async {
    final audio = GameAudio.instance;
    final backend = FakeGameAudioBackend();
    audio.attach(backend);
    addTearDown(audio.detach);

    final game = await _pumpGame(
      tester,
      initial: npatRoomView(
        players: [me, guest],
        view: npatView(letter: 'A'),
        secondsLeft: 60,
      ),
    );
    expect(backend.played, contains('once:$kGameStartTrack'));
    expect(backend.played, isNot(contains('loop:$kGameTrack')));

    await tester.pump(const Duration(seconds: 3));
    expect(backend.played, contains('loop:$kGameTrack'));

    await _tap(tester, find.byKey(const ValueKey('mute-button')));
    expect(backend.muted, isTrue);
    await _tap(tester, find.byKey(const ValueKey('mute-button')));
    expect(backend.muted, isFalse);

    await _push(
      tester,
      game,
      npatRoomView(
        players: [me, guest],
        version: 1,
        view: npatView(
          phase: NpatPhase.results,
          roundPoints: const {'user-1': 10, 'guest-1': 0},
        ),
      ),
    );
    await _tap(tester, find.byKey(const ValueKey('recap-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Recap), findsOneWidget);
    expect(backend.played.last, 'loop:$kRecapTrack');

    Navigator.of(tester.element(find.byType(Recap))).pop();
    await _settle(tester, const Duration(milliseconds: 800));
    expect(find.byType(Recap), findsNothing);
    expect(backend.played.last, 'loop:$kGameTrack');
  });

  testWidgets('all NPAT screens fit a small phone at 200% text', (
    tester,
  ) async {
    final view = npatRoomView(
      players: [me, guest],
      view: npatView(letter: 'A'),
      secondsLeft: 60,
    );
    final game = await _pumpGame(
      tester,
      initial: view,
      textScale: 2,
      size: const Size(360, 800),
    );
    expect(tester.takeException(), isNull);

    await _tap(tester, find.byKey(const ValueKey('letter-tile')));
    expect(tester.takeException(), isNull);
    await _tap(tester, find.byKey(const ValueKey('start-writing-button')));
    expect(tester.takeException(), isNull);

    await _push(
      tester,
      game,
      npatRoomView(
        players: [me, guest],
        version: 1,
        secondsLeft: 8,
        view: npatView(
          phase: NpatPhase.review,
          answers: [
            npatAnswer(
              authorId: 'guest-1',
              category: NpatCategory.place,
              text: 'Atlantis',
            ),
            npatAnswer(
              authorId: 'guest-1',
              category: NpatCategory.animal,
              text: 'Ant',
            ),
          ],
          votesToReject: 1,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await _tap(tester, find.byKey(const ValueKey('keep-answer-button')));
    await _tap(tester, find.byKey(const ValueKey('keep-answer-button')));
    expect(tester.takeException(), isNull);

    await _push(
      tester,
      game,
      npatRoomView(
        players: [me, guest],
        version: 2,
        view: npatView(
          phase: NpatPhase.results,
          roundPoints: const {'user-1': 10, 'guest-1': 0},
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    await _push(
      tester,
      game,
      npatRoomView(
        status: RoomStatus.finished,
        version: 3,
        players: [me, guest],
        view: npatView(
          roundNumber: 5,
          phase: NpatPhase.results,
          roundPoints: const {'user-1': 10, 'guest-1': 0},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
