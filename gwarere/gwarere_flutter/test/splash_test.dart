import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/session/session_cubit.dart';
import 'package:gwarere/features/session/view/session_gate.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:material_ui/material_ui.dart';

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

SessionCubit _cubit() {
  final cubit = SessionCubit(
    repository: FakeSessionRepository(storedUserId: 'user-1'),
    nameStore: InMemoryPlayerNameStore({'user-1': 'Ada'}),
    characterStore: InMemoryPlayerCharacterStore(),
    onboardingStore: InMemoryOnboardingStore(),
  )..start();
  addTearDown(cubit.close);
  return cubit;
}

/// Pumps the gated app, giving the session just enough time to resolve while
/// the reveal animation is still early on.
Future<void> _pump(
  WidgetTester tester,
  SessionCubit cubit, {
  required bool animations,
  Size size = const Size(800, 600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        theme: gwarereLight(),
        localizationsDelegates: wobboLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: !animations,
            textScaler: const TextScaler.linear(1),
          ),
          child: child!,
        ),
        home: SessionGate(
          roomRepository: FakeRoomRepository(),
          lobbyTourStore: InMemoryLobbyTourStore(),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

/// How far outside the screen the furthest mascot reaches, in pixels.
double _worstOverflow(WidgetTester tester, Size screen) {
  var worst = 0.0;
  for (final element in find.byType(GameCharacter).evaluate()) {
    final rect = tester.getRect(find.byWidget(element.widget));
    final outside = [
      -rect.left,
      rect.right - screen.width,
      -rect.top,
      rect.bottom - screen.height,
    ].reduce((a, b) => a > b ? a : b);
    if (outside > worst) worst = outside;
  }
  return worst;
}

void main() {
  setUpAll(loadGameCharacters);

  testWidgets('holds the splash until the reveal has played through', (
    tester,
  ) async {
    await _pump(tester, _cubit(), animations: true);

    // The session is ready long before the animation is.
    expect(find.byType(NameReveal), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Playing as Ada'), findsNothing);

    // …but the app waits for the entrance animation to finish.
    await tester.pump(const Duration(seconds: 3));
    await settle(tester, total: const Duration(milliseconds: 1000));

    expect(find.byType(NameReveal), findsNothing);
    expect(find.text('Playing as Ada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap skips the reveal', (tester) async {
    await _pump(tester, _cubit(), animations: true);
    expect(find.byType(NameReveal), findsOneWidget);

    await tester.tap(find.byType(NameReveal));
    await settle(tester, total: const Duration(milliseconds: 1000));

    expect(find.byType(NameReveal), findsNothing);
    expect(find.text('Playing as Ada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion hands over without waiting', (tester) async {
    await _pump(tester, _cubit(), animations: false);

    expect(find.byType(NameReveal), findsNothing);
    expect(find.text('Playing as Ada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // The cast is dealt a fresh order on every launch, so check the set rather
  // than a position: nobody is dropped or shown twice by the shuffle.
  testWidgets('the reveal shows every mascot exactly once', (tester) async {
    await _pump(tester, _cubit(), animations: true);

    final labels = find
        .byType(GameCharacter)
        .evaluate()
        .map((element) => (element.widget as GameCharacter).semanticLabel)
        .toList();

    expect(
      labels,
      unorderedEquals(<String>[
        'Hausa mascot',
        'Yoruba mascot',
        'Igbo mascot',
      ]),
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(360, 640), Size(800, 600), Size(800, 1400)]) {
    testWidgets('the reveal stays on screen at ${size.width}x${size.height}', (
      tester,
    ) async {
      await _pump(tester, _cubit(), animations: true, size: size);

      var worst = 0.0;
      for (var ms = 0; ms < 3500; ms += 50) {
        await tester.pump(const Duration(milliseconds: 50));
        // Stop at the hand-over: the home screen scrolls its own art around.
        if (find.text('Playing as Ada').evaluate().isNotEmpty) break;
        final outside = _worstOverflow(tester, size);
        if (outside > worst) worst = outside;
      }

      expect(worst, lessThanOrEqualTo(0.5));
      expect(tester.takeException(), isNull);
    });
  }
}
