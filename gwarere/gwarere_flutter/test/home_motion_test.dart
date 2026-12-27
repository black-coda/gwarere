import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/home/view/join_stack.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/session/session_cubit.dart';
import 'package:gwarere/features/session/view/session_gate.dart';
import 'package:gwarere/ui/floating_bits.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:gwarere/ui/tease_bubble.dart';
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

Widget _app(SessionCubit cubit, RoomRepository rooms) {
  return BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      theme: gwarereLight(),
      localizationsDelegates: wobboLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: true, textScaler: TextScaler.linear(1)),
        child: child!,
      ),
      home: SessionGate(
        roomRepository: rooms,
        lobbyTourStore: InMemoryLobbyTourStore(),
      ),
    ),
  );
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

Future<void> _pumpHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(_cubit(), FakeRoomRepository()));
  await settle(tester);
}

void main() {
  setUpAll(loadGameCharacters);

  testWidgets('Home fills the empty space with a deck, a sky and a bubble', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.byType(FloatingBits), findsOneWidget);
    expect(find.byType(JoinStack), findsOneWidget);
    expect(find.byType(TeaseBubble), findsOneWidget);
    expect(find.text('Name Place Animal Thing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the front card turns it over to the rule', (
    tester,
  ) async {
    await _pumpHome(tester);
    final semantics = tester.ensureSemantics();

    final card = find.bySemanticsLabel(
      'Name Place Animal Thing, 2 or more players',
    );
    expect(card, findsOneWidget);

    await tester.tap(card);
    await settle(tester);

    expect(
      find.bySemanticsLabel('Rule for Name Place Animal Thing'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('the character says something after a while', (tester) async {
    await _pumpHome(tester);

    expect(
      find.descendant(
        of: find.byType(TeaseBubble),
        matching: find.byType(Text),
      ),
      findsNothing,
    );

    // The first line is timed for seven seconds after the screen opens.
    await settle(tester, total: const Duration(seconds: 8));

    expect(
      find.descendant(
        of: find.byType(TeaseBubble),
        matching: find.byType(Text),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
