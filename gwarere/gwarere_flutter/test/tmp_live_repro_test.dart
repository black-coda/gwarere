import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/lobby/data/lobby_tour_store.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/lobby/view/lobby_screen.dart';
import 'package:gwarere/features/session/session_cubit.dart';
import 'package:gwarere/features/session/view/session_gate.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import 'support/fakes.dart';

Future<void> _settle(
  WidgetTester tester, {
  // Long enough for the splash to play its 3.6 s reveal animation, crossfade
  // into the app and let the home screen finish its staggered entrance.
  Duration total = const Duration(milliseconds: 7000),
}) async {
  const step = Duration(milliseconds: 100);
  var elapsed = Duration.zero;
  while (elapsed < total) {
    await tester.pump(step);
    elapsed += step;
  }
}

Future<void> _pumpApp(
  WidgetTester tester,
  List<Stream<RoomView>> streams, {
  FakeRoomRepository? rooms,
}) async {
  final repo = rooms ?? FakeRoomRepository(watchStreams: streams);
  final cubit = SessionCubit(
    repository: FakeSessionRepository(storedUserId: 'user-1'),
    nameStore: InMemoryPlayerNameStore({'user-1': 'Ada'}),
    characterStore: InMemoryPlayerCharacterStore({'user-1': 'ada'}),
    onboardingStore: InMemoryOnboardingStore(),
  )..start();
  addTearDown(cubit.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        theme: gwarereLight(),
        localizationsDelegates: wobboLocalizationsDelegates,
        builder: (context, child) => LookAtPointer(child: child!),
        home: SessionGate(
          roomRepository: repo,
          lobbyTourStore: InMemoryLobbyTourStore(),
        ),
      ),
    ),
  );
  await _settle(tester);
}

final _host = player(userId: 'user-1', name: 'Ada', isHost: true);
final _guest = player(userId: 'guest-1', name: 'Tobi');
final _alone = roomView(hostId: 'user-1', players: [_host], version: 0);
final _together = roomView(
  hostId: 'user-1',
  players: [_host, _guest],
  version: 1,
);

void main() {
  setUpAll(Stickers.load);

  testWidgets('repro reconnect banner insertion', (tester) async {
    final first = StreamController<RoomView>();
    final second = StreamController<RoomView>();
    first.add(_alone);
    second.add(_together);
    await _pumpApp(tester, [first.stream, second.stream]);
    await tester.tap(find.text('Create room'));
    await _settle(tester);
    expect(find.byType(LobbyScreen), findsOneWidget);
    debugPrint('--- reconnecting ---');
    first.addError(const RoomUnavailable());
    await first.close();
    await _settle(tester, total: const Duration(milliseconds: 600));
    debugPrint('--- recovered ---');
    await _settle(tester, total: const Duration(seconds: 5));
    expect(find.text('Reconnecting'), findsNothing);
    debugPrint('--- done ---');
  });

  testWidgets('repro leave error notice insertion', (tester) async {
    final first = StreamController<RoomView>();
    final second = StreamController<RoomView>();
    first.add(_alone);
    second.add(_together);
    final rooms = FakeRoomRepository(
      watchStreams: [first.stream, second.stream],
      leaveError: const RoomUnavailable(),
    );
    await _pumpApp(tester, [], rooms: rooms);
    await tester.tap(find.text('Create room'));
    await _settle(tester);
    await tester.ensureVisible(find.text('Leave room'));
    await tester.tap(find.text('Leave room'));
    await _settle(tester);
    await tester.tap(find.text('Leave'));
    await _settle(tester, total: const Duration(seconds: 5));
    debugPrint('--- notice done ---');
  });

  testWidgets('repro host notice insertion', (tester) async {
    final watch = StreamController<RoomView>();
    watch.add(_together);
    await _pumpApp(tester, [watch.stream]);
    await tester.ensureVisible(find.text('Join room'));
    await tester.tap(find.text('Join room'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'ABCD');
    await _settle(tester, total: const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Join room'));
    await tester.tap(find.text('Join room'));
    await _settle(tester);
    expect(find.byType(LobbyScreen), findsOneWidget);
    debugPrint('--- host notice ---');
    watch.add(
      roomView(
        hostId: 'user-1',
        players: [player(userId: 'user-1', name: 'Ada', isHost: true)],
        version: 2,
      ),
    );
    await _settle(tester, total: const Duration(seconds: 5));
    debugPrint('--- host notice done ---');
  });
}
