import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/games/view/game_detail_screen.dart';
import 'package:gwarere/features/games/view/games_screen.dart';
import 'package:gwarere/features/lobby/view/lobby_screen.dart';
import 'package:gwarere/features/session/session_cubit.dart';
import 'package:gwarere/features/session/view/session_gate.dart';
import 'package:gwarere/ui/game_card.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:gwarere_client/gwarere_client.dart';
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

Future<void> _pumpApp(
  WidgetTester tester, {
  required FakeRoomRepository rooms,
}) async {
  final cubit = SessionCubit(
    repository: FakeSessionRepository(storedUserId: 'user-1'),
    nameStore: InMemoryPlayerNameStore({'user-1': 'Ada'}),
    characterStore: InMemoryPlayerCharacterStore({'user-1': 'leila'}),
    onboardingStore: InMemoryOnboardingStore(),
  )..start();
  addTearDown(cubit.close);
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BlocProvider.value(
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
    ),
  );
  await settle(tester);
}

/// Leaves Home for the Games tab, where the list of cards lives.
Future<void> _openGames(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.casino_rounded));
  await settle(tester);
}

/// The NPAT card: the catalog lists more than one game, so the tests pick
/// the card by name instead of by position.
Finder _card() => find.descendant(
  of: find.byType(GamesScreen),
  matching: find.byWidgetPredicate(
    (widget) => widget is GameCard && widget.name == 'I Call On (Auto Mode)',
  ),
);

Finder _inDetail(Finder finder) => find.descendant(
  of: find.byType(GameDetailScreen),
  matching: finder,
);

Future<void> _tapWork(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(loadGameCharacters);

  testWidgets('a card opens the game screen with its rules and scoring', (
    tester,
  ) async {
    await _pumpApp(tester, rooms: FakeRoomRepository());
    await _openGames(tester);

    // The list shows the game, not a tick: nothing here is selected.
    expect(_card(), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    await tester.tap(_card());
    await settle(tester);

    expect(find.byType(GameDetailScreen), findsOneWidget);
    expect(
      _inDetail(find.text('I Call On (Auto Mode)')),
      findsOneWidget,
    );
    expect(
      _inDetail(find.text('How to play')),
      findsOneWidget,
    );
    expect(
      _inDetail(find.text('One letter, four answers. Rare answers win more.')),
      findsOneWidget,
    );
    expect(_inDetail(find.text('2+ players')), findsOneWidget);
    expect(_inDetail(find.text('90 sec')), findsOneWidget);
    expect(_inDetail(find.text('5 rounds')), findsOneWidget);
    expect(_inDetail(find.text('Scoring')), findsOneWidget);
    expect(_inDetail(find.text('An answer nobody else wrote')), findsOneWidget);
    expect(_inDetail(find.text('10')), findsOneWidget);
    expect(
      _inDetail(find.text('A tied vote leaves the answer in.')),
      findsOneWidget,
    );
    expect(_inDetail(find.text('Play')), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the catalog sits in a two-column grid', (tester) async {
    await _pumpApp(tester, rooms: FakeRoomRepository());
    await _openGames(tester);

    Finder tile(String name) => find.descendant(
      of: find.byType(GamesScreen),
      matching: find.byWidgetPredicate(
        (widget) => widget is GameCard && widget.tile && widget.name == name,
      ),
    );

    final left = tester.getRect(tile('I Call On (Auto Mode)'));
    final right = tester.getRect(tile('I Call On (O.G)'));
    final below = tester.getRect(tile('X and O'));

    // The first two share a row: level tops, the same width, side by side.
    expect(left.top, moreOrLessEquals(right.top, epsilon: 1));
    expect(left.width, moreOrLessEquals(right.width, epsilon: 1));
    expect(left.right, lessThanOrEqualTo(right.left));

    // The third starts the next row in the left column, right half open.
    expect(below.top, greaterThanOrEqualTo(left.bottom));
    expect(below.left, moreOrLessEquals(left.left, epsilon: 1));
    expect(below.right, lessThan(right.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('back returns to the list', (tester) async {
    await _pumpApp(tester, rooms: FakeRoomRepository());
    await _openGames(tester);

    await tester.tap(_card());
    await settle(tester);
    expect(find.byType(GameDetailScreen), findsOneWidget);

    // No back button in the bar: leaving is the system back gesture, which
    // the screen's PopScope routes to its own pop.
    await tester.binding.handlePopRoute();
    await settle(tester);

    expect(find.byType(GameDetailScreen), findsNothing);
    expect(_card(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('create room starts a room of this game and hands over', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final gate = Completer<void>();
    final rooms = FakeRoomRepository(
      watchStreams: [watch.stream],
      createGate: gate,
    );
    watch.add(
      roomView(
        hostId: 'user-1',
        players: [player(userId: 'user-1', name: 'Ada', isHost: true)],
      ),
    );

    await _pumpApp(tester, rooms: rooms);
    await _openGames(tester);
    await tester.tap(_card());
    await settle(tester);

    await _tapWork(
      tester,
      find.byKey(const ValueKey('create-game-room-button')),
    );

    // The request is for this game, with this player's name and character.
    expect(rooms.createCalls, [
      const CreateCall(
        name: 'Ada',
        gameId: 'npat',
        duplicatePoints: 5,
        character: 'leila',
      ),
    ]);

    gate.complete();
    await settle(tester);

    // The room opens, so the screen hands over to the lobby.
    expect(find.byType(GameDetailScreen), findsNothing);
    expect(find.byType(LobbyScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
