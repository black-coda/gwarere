import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/lobby/data/lobby_tour_store.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/onboarding/onboarding_store.dart';
import 'package:gwarere/features/session/session_cubit.dart';
import 'package:gwarere/features/session/view/session_gate.dart';
import 'package:gwarere/main.dart';
import 'package:gwarere/ui/g_buttons.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import 'support/fakes.dart';

/// Pumps frames for [total] of fake time. Wobbo stickers never settle, so
/// tests pump a fixed length instead of waiting for the tree to be still.
Future<void> settle(
  WidgetTester tester, {
  Duration total = const Duration(milliseconds: 2500),
}) async {
  const step = Duration(milliseconds: 100);
  var elapsed = Duration.zero;
  while (elapsed < total) {
    await tester.pump(step);
    elapsed += step;
  }
}

Widget _app(
  SessionCubit cubit,
  RoomRepository rooms, {
  LobbyTourStore? lobbyTourStore,
  double textScale = 1,
  bool reduceMotion = true,
}) {
  return BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      theme: gwarereLight(),
      localizationsDelegates: wobboLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduceMotion,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: SessionGate(
        roomRepository: rooms,
        lobbyTourStore: lobbyTourStore ?? InMemoryLobbyTourStore(),
      ),
    ),
  );
}

SessionCubit _cubit({
  FakeSessionRepository? repository,
  InMemoryPlayerNameStore? nameStore,
  InMemoryPlayerCharacterStore? characterStore,
  InMemoryOnboardingStore? onboardingStore,
}) {
  final cubit = SessionCubit(
    repository: repository ?? FakeSessionRepository(),
    nameStore: nameStore ?? InMemoryPlayerNameStore(),
    characterStore: characterStore ?? InMemoryPlayerCharacterStore(),
    onboardingStore: onboardingStore ?? InMemoryOnboardingStore(),
  )..start();
  addTearDown(cubit.close);
  return cubit;
}

Future<void> _pumpApp(
  WidgetTester tester,
  SessionCubit cubit,
  RoomRepository rooms, {
  double textScale = 1,
  Size size = const Size(800, 1400),
  bool reduceMotion = true,
  LobbyTourStore? lobbyTourStore,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _app(
      cubit,
      rooms,
      textScale: textScale,
      reduceMotion: reduceMotion,
      lobbyTourStore: lobbyTourStore,
    ),
  );
  await settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settle(tester);
}

Finder _characterLabeled(String label, {String? character}) =>
    find.byWidgetPredicate(
      (widget) =>
          widget is GameCharacter &&
          widget.semanticLabel == label &&
          (character == null || widget.character == character),
    );

String _fieldText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller?.text ?? '';

void main() {
  setUpAll(loadGameCharacters);

  testWidgets('shows Home once signed in with a remembered name', (
    tester,
  ) async {
    final cubit = _cubit(
      repository: FakeSessionRepository(storedUserId: 'user-1'),
      nameStore: InMemoryPlayerNameStore({'user-1': 'Ada'}),
    );

    await _pumpApp(tester, cubit, FakeRoomRepository());

    expect(find.text('Gwaréré'), findsOneWidget);
    expect(find.text('Playing as Ada'), findsOneWidget);
    expect(find.text('Name Place Animal Thing'), findsOneWidget);
    expect(find.text('Create room'), findsOneWidget);
    expect(find.text('Join room'), findsOneWidget);
    expect(find.byType(GameCharacter), findsWidgets);
  });

  testWidgets('wraps the app in LookAtPointer', (tester) async {
    final cubit = _cubit(
      repository: FakeSessionRepository(storedUserId: 'user-1'),
      nameStore: InMemoryPlayerNameStore({'user-1': 'Ada'}),
    );
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      GwarereApp(
        sessionCubit: cubit,
        roomRepository: FakeRoomRepository(),
        lobbyTourStore: InMemoryLobbyTourStore(),
      ),
    );
    // This app keeps motion on, so wait out the splash's reveal animation.
    await settle(tester, total: const Duration(seconds: 7));

    expect(find.byType(LookAtPointer), findsOneWidget);
    expect(find.text('Playing as Ada'), findsOneWidget);
  });

  testWidgets(
    'first run walks through five steps, saves each and opens a room',
    (
      tester,
    ) async {
      final nameStore = InMemoryPlayerNameStore();
      final characterStore = InMemoryPlayerCharacterStore();
      final onboardingStore = InMemoryOnboardingStore();
      final gate = Completer<void>();
      final rooms = FakeRoomRepository(createGate: gate);
      final cubit = _cubit(
        repository: FakeSessionRepository(newUserId: 'user-new'),
        nameStore: nameStore,
        characterStore: characterStore,
        onboardingStore: onboardingStore,
      );

      await _pumpApp(tester, cubit, rooms);

      // 1. Hello.
      expect(find.text('Step 1 of 5'), findsOneWidget);
      expect(find.text('Welcome to Gwaréré'), findsOneWidget);
      expect(_characterLabeled('Ada, your guide'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
      await _tap(tester, find.text("Let's go"));
      expect(find.text('Step 2 of 5'), findsOneWidget);
      expect(find.text('Try one'), findsOneWidget);
      expect(onboardingStore.progress['user-new']?.step, 1);

      // 2. Try it: a wrong letter is answered with words and a surprised guide.
      await tester.enterText(find.byType(TextField), 'Lion');
      await settle(tester);
      await _tap(tester, find.text('Try it'));
      expect(
        find.text('Close! Try a word that starts with T.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);

      // A single word with a whole answer moves on.
      await tester.enterText(find.byType(TextField), 'T');
      await settle(tester);
      await _tap(tester, find.text('Try it'));
      expect(
        find.text('Add a whole word that starts with T.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'Tiger');
      await settle(tester);
      await _tap(tester, find.text('Try it'));
      expect(find.text('Tiger! That works for T.'), findsOneWidget);
      expect(onboardingStore.progress['user-new']?.answer, 'Tiger');
      await _tap(tester, find.text('Next'));
      expect(find.text('Step 3 of 5'), findsOneWidget);
      expect(onboardingStore.progress['user-new']?.step, 2);

      // 3. Pick your character: quiet until picked, note says what is missing.
      expect(find.text('Pick your character'), findsOneWidget);
      expect(find.text('Pick a character to go on.'), findsOneWidget);
      final next = find.byType(GStickerButton);
      expect(tester.widget<GStickerButton>(next).onTap, isNull);
      await _tap(tester, find.text('Leila'));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text('Pick a character to go on.'), findsNothing);
      expect(tester.widget<GStickerButton>(next).onTap, isNotNull);
      await _tap(tester, find.text('Next'));
      expect(find.text('Step 4 of 5'), findsOneWidget);
      expect(characterStore.characters['user-new'], 'leila');

      // 4. Type your name.
      expect(find.text('What should we call you?'), findsOneWidget);
      expect(find.text('Type your name to go on.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Adéọlá Ọ̀ṣun');
      await settle(tester);
      expect(find.text('Type your name to go on.'), findsNothing);
      await _tap(tester, find.text('Next'));
      expect(find.text('Step 5 of 5'), findsOneWidget);
      expect(nameStore.names['user-new'], 'Adéọlá Ọ̀ṣun');

      // 5. Result player card, Create room.
      expect(find.text("You're ready"), findsOneWidget);
      expect(find.text('Adéọlá Ọ̀ṣun'), findsOneWidget);
      expect(find.text('Create room'), findsOneWidget);
      expect(find.text('Join room'), findsOneWidget);
      await _tap(tester, find.text('Create room'));

      expect(find.text('Creating room…'), findsOneWidget);
      expect(rooms.createCalls, [
        const CreateCall(
          name: 'Adéọlá Ọ̀ṣun',
          gameId: 'npat',
          duplicatePoints: 5,
          character: 'leila',
        ),
      ]);
      expect(
        onboardingStore.progress['user-new'],
        const OnboardingProgress(
          step: 4,
          answer: 'Tiger',
          character: 'leila',
          done: true,
        ),
      );

      gate.complete();
      await settle(tester);
      expect(find.text('Opening room…'), findsOneWidget);
    },
  );

  testWidgets('result card can join a room instead', (tester) async {
    final rooms = FakeRoomRepository();
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
      nameStore: InMemoryPlayerNameStore({'user-new': 'Tobi'}),
      characterStore: InMemoryPlayerCharacterStore(),
      onboardingStore: InMemoryOnboardingStore({
        'user-new': const OnboardingProgress(
          step: 4,
          answer: 'Tiger',
          character: 'kofi',
        ),
      }),
    );

    await _pumpApp(tester, cubit, rooms);
    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(
      _characterLabeled('Tobi, your character', character: 'kofi'),
      findsOneWidget,
    );

    await _tap(tester, find.text('Join room'));
    expect(find.text('Join a room'), findsOneWidget);
    expect(rooms.joinCalls, isEmpty);
  });

  testWidgets('Skip jumps past the try-it step and Back keeps answers', (
    tester,
  ) async {
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
      onboardingStore: InMemoryOnboardingStore({
        'user-new': const OnboardingProgress(step: 1, answer: 'Tiger'),
      }),
    );

    await _pumpApp(tester, cubit, FakeRoomRepository());
    expect(find.text('Step 2 of 5'), findsOneWidget);
    expect(_fieldText(tester), 'Tiger');

    await _tap(tester, find.text('Skip'));
    expect(find.text('Step 3 of 5'), findsOneWidget);

    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Step 2 of 5'), findsOneWidget);
    expect(_fieldText(tester), 'Tiger');

    await _tap(tester, find.text('Next'));
    expect(find.text('Step 3 of 5'), findsOneWidget);

    await _tap(tester, find.text('Ada'));
    await _tap(tester, find.text('Next'));
    expect(find.text('Step 4 of 5'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Tobi');
    await settle(tester);
    await _tap(tester, find.text('Next'));
    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(find.text('Tobi'), findsOneWidget);

    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Step 4 of 5'), findsOneWidget);
    expect(_fieldText(tester), 'Tobi');
  });

  testWidgets('resumes onboarding at the saved step', (tester) async {
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
      nameStore: InMemoryPlayerNameStore({'user-new': 'Ada'}),
      onboardingStore: InMemoryOnboardingStore({
        'user-new': const OnboardingProgress(
          step: 3,
          answer: 'Tiger',
          character: 'zoe',
        ),
      }),
    );

    await _pumpApp(tester, cubit, FakeRoomRepository());

    expect(find.text('Step 4 of 5'), findsOneWidget);
    expect(_fieldText(tester), 'Ada');
    expect(
      _characterLabeled('Your character', character: 'zoe'),
      findsOneWidget,
    );
  });

  testWidgets('explains what is wrong with a name before saving', (
    tester,
  ) async {
    final nameStore = InMemoryPlayerNameStore();
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
      nameStore: nameStore,
      onboardingStore: InMemoryOnboardingStore({
        'user-new': const OnboardingProgress(step: 3, character: 'ada'),
      }),
    );

    await _pumpApp(tester, cubit, FakeRoomRepository());
    expect(find.text('Step 4 of 5'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'a' * 21);
    await settle(tester);
    expect(
      find.text('Use 20 characters or fewer for your name.'),
      findsOneWidget,
    );
    expect(
      tester.widget<GStickerButton>(find.byType(GStickerButton)).onTap,
      isNull,
    );
    await _tap(tester, find.text('Next'));
    expect(find.text('Step 4 of 5'), findsOneWidget);
    expect(nameStore.names, isEmpty);
  });

  testWidgets('explains a storage problem and stays on the name step', (
    tester,
  ) async {
    final nameStore = InMemoryPlayerNameStore()..writeError = Exception('disk');
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
      nameStore: nameStore,
      onboardingStore: InMemoryOnboardingStore({
        'user-new': const OnboardingProgress(step: 3, character: 'ada'),
      }),
    );

    await _pumpApp(tester, cubit, FakeRoomRepository());
    await tester.enterText(find.byType(TextField), 'Ada');
    await settle(tester);
    await _tap(tester, find.text('Next'));

    expect(find.text('Could not save your name. Try again.'), findsOneWidget);
    expect(find.text('Step 4 of 5'), findsOneWidget);
  });

  testWidgets('keeps the step and explains when progress cannot be saved', (
    tester,
  ) async {
    final onboardingStore = InMemoryOnboardingStore()
      ..writeError = Exception('disk');
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
      onboardingStore: onboardingStore,
    );

    await _pumpApp(tester, cubit, FakeRoomRepository());
    await _tap(tester, find.text("Let's go"));

    expect(
      find.text('Could not save your progress. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Step 1 of 5'), findsOneWidget);
  });

  testWidgets('shows an error and retries when sign-in failed', (
    tester,
  ) async {
    final repository = FakeSessionRepository()
      ..signInError = Exception('offline');
    final cubit = _cubit(repository: repository);

    await _pumpApp(tester, cubit, FakeRoomRepository());

    expect(find.text('Could not connect'), findsOneWidget);
    expect(find.textContaining('Could not start a session'), findsOneWidget);

    await _tap(tester, find.text('Try again'));

    expect(find.text('Step 1 of 5'), findsOneWidget);
  });

  testWidgets('lets the player change their name from Home', (tester) async {
    final nameStore = InMemoryPlayerNameStore({'user-1': 'Ada'});
    final cubit = _cubit(
      repository: FakeSessionRepository(storedUserId: 'user-1'),
      nameStore: nameStore,
    );

    await _pumpApp(tester, cubit, FakeRoomRepository());

    await _tap(tester, find.text('Change name'));
    expect(find.text('Change your name'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Tobi  ');
    await settle(tester);
    await _tap(tester, find.text('Save name'));

    expect(find.text('Playing as Tobi'), findsOneWidget);
    expect(nameStore.names['user-1'], 'Tobi');
  });

  testWidgets('fits onboarding and Home at 200% text on a small phone', (
    tester,
  ) async {
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
    );

    await _pumpApp(
      tester,
      cubit,
      FakeRoomRepository(),
      textScale: 2,
      size: const Size(360, 800),
    );

    expect(find.text('Step 1 of 5'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _tap(tester, find.text("Let's go"));
    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Skip'));
    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Ada'));
    await _tap(tester, find.text('Next'));
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), 'Ada');
    await settle(tester);
    await _tap(tester, find.text('Next'));
    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Create room'));
    expect(find.text('Opening room…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reduce Motion keeps stickers still', (tester) async {
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
    );
    await _pumpApp(tester, cubit, FakeRoomRepository(), reduceMotion: true);

    final stickers = tester.widgetList<Sticker>(
      find.descendant(
        of: find.byType(GameCharacter),
        matching: find.byType(Sticker),
      ),
    );
    expect(stickers, isNotEmpty);
    for (final sticker in stickers) {
      expect(sticker.moves, isFalse);
      expect(sticker.blinks, isFalse);
    }
  });

  testWidgets('full motion onboarding works without settling', (tester) async {
    final cubit = _cubit(
      repository: FakeSessionRepository(newUserId: 'user-new'),
    );
    await _pumpApp(
      tester,
      cubit,
      FakeRoomRepository(),
      reduceMotion: false,
    );
    // The splash holds the app until its entrance animation has played through.
    await tester.pump(const Duration(milliseconds: 1500));
    await settle(tester);
    expect(find.text('Step 1 of 5'), findsOneWidget);

    await _tap(tester, find.text("Let's go"));
    expect(find.text('Try one'), findsOneWidget);
    // The guide keeps still while the player types.
    final typingStickers = tester.widgetList<Sticker>(
      find.byType(Sticker),
    );
    expect(typingStickers.first.moves, isFalse);
    expect(typingStickers.first.blinks, isFalse);

    await tester.enterText(find.byType(TextField), 'Tiger');
    await settle(tester);
    await _tap(tester, find.text('Try it'));
    expect(find.text('Tiger! That works for T.'), findsOneWidget);
  });
}
