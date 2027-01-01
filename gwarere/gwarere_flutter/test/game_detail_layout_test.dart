import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/games/view/game_detail_screen.dart';
import 'package:gwarere/features/games/view/games_screen.dart';
import 'package:gwarere/features/session/session_cubit.dart';
import 'package:gwarere/features/session/view/session_gate.dart';
import 'package:gwarere/ui/game_card.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

/// Pumps frames for [total] of fake time instead of settling: wobbo stickers
/// and banners keep moving, so tests pump a known length of time.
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

/// The whole flow up to the game's own screen, on a phone of [size] with
/// [scale] text, wearing a status bar and a home indicator so the safe
/// areas are real.
Future<void> _openDetail(
  WidgetTester tester, {
  required Size size,
  double scale = 1,
}) async {
  final cubit = SessionCubit(
    repository: FakeSessionRepository(storedUserId: 'user-1'),
    nameStore: InMemoryPlayerNameStore({'user-1': 'Ada'}),
    characterStore: InMemoryPlayerCharacterStore({'user-1': 'leila'}),
    onboardingStore: InMemoryOnboardingStore(),
  )..start();
  addTearDown(cubit.close);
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
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
            padding: const EdgeInsets.only(top: 47, bottom: 34),
            viewPadding: const EdgeInsets.only(top: 47, bottom: 34),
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
  await settle(tester);
  await tester.tap(find.byIcon(Icons.casino_rounded));
  await settle(tester);
  await tester.tap(
    find.descendant(
      of: find.byType(GamesScreen),
      // The catalog lists more than one game; these tests are about NPAT.
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is GameCard && widget.name == 'I Call On (Auto Mode)',
      ),
    ),
  );
  await settle(tester);
}

Finder _inDetail(Finder finder) => find.descendant(
  of: find.byType(GameDetailScreen),
  matching: finder,
);

/// The screen holds up wherever it runs: nothing under the status bar or
/// behind the home indicator, Play always in reach, and a scroll to the
/// end brings the collapsed title into the bar without a single overflow.
Future<void> _holdsUp(
  WidgetTester tester, {
  required Size size,
  double scale = 1,
}) async {
  await _openDetail(tester, size: size, scale: scale);
  expect(find.byType(GameDetailScreen), findsOneWidget);

  final screen = tester.view.physicalSize;
  final play = find.byKey(const ValueKey('create-game-room-button'));

  // At rest the header starts below the status bar and Play sits above
  // the home indicator.
  expect(
    tester.getTopLeft(_inDetail(find.byType(GameCharacter))).dy,
    greaterThanOrEqualTo(47),
  );
  expect(
    tester.getRect(play).bottom,
    lessThanOrEqualTo(screen.height - 34),
  );
  expect(tester.takeException(), isNull);

  // The small title waits in the bar while the header's own title shows.
  final barTitle = find.text('I Call On (Auto Mode)');
  double titleOpacity() =>
      // Closest ancestor first, so this is the fade we built around it.
      (find
                  .ancestor(of: barTitle, matching: find.byType(Opacity))
                  .evaluate()
                  .first
                  .widget
              as Opacity)
          .opacity;
  expect(titleOpacity(), 0);

  // Scroll to the end: Play stays in reach, the title takes over the bar,
  // and nothing overflows.
  final scroll = _inDetail(find.byType(CustomScrollView));
  await tester.drag(scroll, const Offset(0, -4000));
  await settle(tester);
  expect(tester.takeException(), isNull);
  expect(tester.getRect(play).bottom, lessThanOrEqualTo(screen.height - 34));
  expect(play.hitTestable(), findsOneWidget);
  expect(titleOpacity(), 1);

  // And back to the top, where the header's title returns.
  await tester.drag(scroll, const Offset(0, 4000));
  await settle(tester);
  expect(tester.takeException(), isNull);
  expect(titleOpacity(), 0);
}

void main() {
  setUpAll(loadGameCharacters);

  testWidgets('holds up on a small phone', (tester) async {
    await _holdsUp(tester, size: const Size(320, 568));
  });

  testWidgets('holds up on a large phone', (tester) async {
    await _holdsUp(tester, size: const Size(430, 932));
  });

  testWidgets('holds up at 200% text', (tester) async {
    await _holdsUp(tester, size: const Size(390, 844), scale: 2);
  });

  testWidgets('the title reads as two even lines', (tester) async {
    await _openDetail(tester, size: const Size(430, 932));

    // Two lines of the headline's34px line height, not a ragged three.
    final title = _inDetail(find.text('I Call On\n(Auto Mode)'));
    expect(tester.getSize(title).height, moreOrLessEquals(68, epsilon: 1));
    expect(tester.takeException(), isNull);
  });
}
