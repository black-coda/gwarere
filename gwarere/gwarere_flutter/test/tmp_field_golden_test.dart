import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/lobby/data/lobby_tour_store.dart';
import 'package:gwarere/features/onboarding/onboarding_store.dart';
import 'package:gwarere/features/session/session_cubit.dart';
import 'package:gwarere/features/session/view/session_gate.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

/// Pumps frames for [total] of fake time: wobbo stickers never settle.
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

SessionCubit _cubit({bool signedIn = false}) {
  if (signedIn) {
    final cubit = SessionCubit(
      repository: FakeSessionRepository(storedUserId: 'user-1'),
      nameStore: InMemoryPlayerNameStore(const {'user-1': 'Ada'}),
      characterStore: InMemoryPlayerCharacterStore(const {'user-1': 'ada'}),
      onboardingStore: InMemoryOnboardingStore(),
    )..start();
    addTearDown(cubit.close);
    return cubit;
  }
  // Fresh user parked on the "what should we call you?" step.
  final cubit = SessionCubit(
    repository: FakeSessionRepository(newUserId: 'user-new'),
    nameStore: InMemoryPlayerNameStore(),
    characterStore: InMemoryPlayerCharacterStore(),
    onboardingStore: InMemoryOnboardingStore({
      'user-new': const OnboardingProgress(step: 3, character: 'kofi'),
    }),
  )..start();
  addTearDown(cubit.close);
  return cubit;
}

Future<void> _pump(WidgetTester tester, SessionCubit cubit) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        theme: gwarereLight(),
        localizationsDelegates: wobboLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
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
}

void main() {
  setUpAll(loadGameCharacters);

  testWidgets('onboarding name field', (tester) async {
    await _pump(tester, _cubit());
    // ignore: avoid_print
    print('TEXTFIELDS: ${find.byType(TextField).evaluate().length}');
    // ignore: avoid_print
    print(
      'TEXTS: ${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).toList()}',
    );

    if (find.byType(TextField).evaluate().isNotEmpty) {
      await tester.enterText(find.byType(TextField), 'Toyin');
      await settle(tester);
    }
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('tmp_goldens/onboarding_name.png'),
    );
  });

  testWidgets('join room code field', (tester) async {
    await _pump(tester, _cubit(signedIn: true));
    expect(find.text('Join room'), findsOneWidget);

    await tester.ensureVisible(find.text('Join room'));
    await tester.tap(find.text('Join room'));
    await settle(tester);
    expect(find.text('Join a room'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'abcd');
    await settle(tester);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('tmp_goldens/join_code.png'),
    );
  });
}
