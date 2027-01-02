import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/lobby/bloc/room_bloc.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/xo/view/xo_game_screen.dart';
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
          child: XoGameScreen(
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
      gameId: 'xo',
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

void main() {
  setUpAll(loadGameCharacters);

  final me = player(
    userId: 'user-1',
    name: 'Ada',
    character: 'ada',
    isHost: true,
  );
  final guest = player(userId: 'guest-1', name: 'Tobi', character: 'kofi');

  testWidgets('the board opens with X to move and a tap sends the mark', (
    tester,
  ) async {
    final view = xoRoomView(players: [me, guest], view: xoView());
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('ROOM ABCD'), findsOneWidget);
    expect(find.text('Match 1 of 5'), findsOneWidget);
    expect(find.text('Your move'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Tobi'), findsOneWidget);
    expect(find.text('Three in a row wins the match.'), findsOneWidget);
    for (var cell = 0; cell < 9; cell++) {
      expect(find.byKey(ValueKey('cell-$cell')), findsOneWidget);
    }
    // With room on the clock there is no countdown on screen at all.
    expect(find.textContaining('s left'), findsNothing);

    await _tap(tester, find.byKey(const ValueKey('cell-4')));
    expect(game.rooms.actionCalls, hasLength(1));
    final sent = game.rooms.actionCalls.single.action as PlaceMark;
    expect(sent.cell, 4);
  });

  testWidgets('the board takes no tap while the opponent is to move', (
    tester,
  ) async {
    final view = xoRoomView(
      players: [me, guest],
      view: xoView(toMoveId: 'guest-1'),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('Tobi is thinking…'), findsOneWidget);
    expect(find.text('Your move'), findsNothing);

    await _tap(tester, find.byKey(const ValueKey('cell-0')));
    expect(game.rooms.actionCalls, isEmpty);
  });

  testWidgets('an occupied square takes no tap, an empty one does', (
    tester,
  ) async {
    final view = xoRoomView(
      players: [me, guest],
      view: xoView(board: const [1, 0, 0, 0, 2, 0, 0, 0, 0]),
    );
    final game = await _pumpGame(tester, initial: view);

    await _tap(tester, find.byKey(const ValueKey('cell-0')));
    expect(game.rooms.actionCalls, isEmpty);
    await _tap(tester, find.byKey(const ValueKey('cell-4')));
    expect(game.rooms.actionCalls, isEmpty);

    await _tap(tester, find.byKey(const ValueKey('cell-8')));
    expect(game.rooms.actionCalls, hasLength(1));
    expect(
      (game.rooms.actionCalls.single.action as PlaceMark).cell,
      8,
    );
  });

  testWidgets('the countdown warns only once the clock runs down', (
    tester,
  ) async {
    final view = xoRoomView(
      players: [me, guest],
      view: xoView(),
      secondsLeft: 8,
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('8s left'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('7s left'), findsOneWidget);

    // A fresh view from the server resets the local clock to its seconds.
    await _push(
      tester,
      game,
      xoRoomView(players: [me, guest], view: xoView(), secondsLeft: 6),
    );
    expect(find.text('6s left'), findsOneWidget);

    // Results carry no clock, so the warning goes with it.
    await _push(
      tester,
      game,
      xoRoomView(
        players: [me, guest],
        view: xoView(
          phase: XoPhase.results,
          winnerId: 'user-1',
          toMoveId: null,
          roundPoints: const {'user-1': 10, 'guest-1': 0},
        ),
      ),
    );
    expect(find.textContaining('s left'), findsNothing);
  });

  testWidgets('a refused move reads as an error banner', (tester) async {
    final view = xoRoomView(players: [me, guest], view: xoView());
    final game = await _pumpGame(tester, initial: view);
    game.rooms.actError = const RoomRejected('That square is taken.');

    await _tap(tester, find.byKey(const ValueKey('cell-4')));
    expect(game.rooms.actionCalls, hasLength(1));
    expect(find.text('That square is taken.'), findsOneWidget);

    // Dismissing it clears the error, not the board.
    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pump();
    expect(find.text('That square is taken.'), findsNothing);
    expect(find.byKey(const ValueKey('cell-4')), findsOneWidget);
  });

  testWidgets('results show the match and the host starts the next one', (
    tester,
  ) async {
    final view = xoRoomView(
      players: [
        player(
          userId: 'user-1',
          name: 'Ada',
          character: 'ada',
          score: 10,
          isHost: true,
        ),
        player(
          userId: 'guest-1',
          name: 'Tobi',
          character: 'kofi',
          score: 0,
        ),
      ],
      view: xoView(
        phase: XoPhase.results,
        toMoveId: null,
        winnerId: 'user-1',
        roundPoints: const {'user-1': 10, 'guest-1': 0},
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('Match 1 results'), findsOneWidget);
    expect(find.text('You win the match!'), findsOneWidget);
    expect(find.text('10 points to the winner'), findsOneWidget);
    expect(find.byKey(const ValueKey('score-column-user-1')), findsOneWidget);
    expect(find.text('You are 1st · 10 points'), findsOneWidget);

    await _tapWork(tester, find.byKey(const ValueKey('next-match-button')));
    expect(game.rooms.nextRoundCalls, [7]);
  });

  testWidgets('a drawn match says so and pays both players', (tester) async {
    final view = xoRoomView(
      players: [me, guest],
      view: xoView(
        phase: XoPhase.results,
        toMoveId: null,
        roundPoints: const {'user-1': 5, 'guest-1': 5},
      ),
    );
    await _pumpGame(tester, initial: view);

    expect(find.text('Draw match'), findsOneWidget);
    expect(find.text('5 points to each of you'), findsOneWidget);
    expect(find.text('You win the match!'), findsNothing);
  });

  testWidgets('the host can call it early with the character sad', (
    tester,
  ) async {
    final players = [
      player(
        userId: 'user-1',
        name: 'Ada',
        character: 'ada',
        score: 15,
        isHost: true,
      ),
      player(userId: 'guest-1', name: 'Tobi', character: 'kofi', score: 10),
    ];
    final view = xoRoomView(
      players: players,
      view: xoView(
        roundNumber: 3,
        phase: XoPhase.results,
        toMoveId: null,
        winnerId: 'guest-1',
        roundPoints: const {'user-1': 0, 'guest-1': 10},
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.text('Tobi wins the match'), findsOneWidget);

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
      xoRoomView(
        status: RoomStatus.finished,
        players: players,
        view: xoView(
          roundNumber: 3,
          phase: XoPhase.results,
          toMoveId: null,
          winnerId: 'guest-1',
          roundPoints: const {'user-1': 0, 'guest-1': 10},
        ),
      ),
    );
    expect(find.byKey(const ValueKey('winners-view')), findsOneWidget);
    expect(find.text('Game over · after 3 matches'), findsOneWidget);
  });

  testWidgets('a player who is not the host only waits for the next match', (
    tester,
  ) async {
    final view = xoRoomView(
      hostId: 'guest-1',
      players: [me, guest],
      view: xoView(
        roundNumber: 2,
        phase: XoPhase.results,
        toMoveId: null,
        winnerId: 'user-1',
        roundPoints: const {'user-1': 10, 'guest-1': 0},
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.byKey(const ValueKey('end-game-button')), findsNothing);
    expect(find.byKey(const ValueKey('next-match-button')), findsNothing);
    expect(
      find.text('Waiting for Tobi to start the next match.'),
      findsOneWidget,
    );
    expect(game.rooms.endGameCalls, isEmpty);
    expect(game.rooms.nextRoundCalls, isEmpty);
  });

  testWidgets('the fifth match ends the game on the winners screen', (
    tester,
  ) async {
    final view = xoRoomView(
      status: RoomStatus.finished,
      players: [
        player(
          userId: 'user-1',
          name: 'Ada',
          character: 'ada',
          score: 30,
          isHost: true,
        ),
        player(userId: 'guest-1', name: 'Tobi', character: 'kofi', score: 20),
      ],
      view: xoView(
        roundNumber: 5,
        phase: XoPhase.results,
        toMoveId: null,
        winnerId: 'user-1',
        roundPoints: const {'user-1': 10, 'guest-1': 0},
      ),
    );
    final game = await _pumpGame(tester, initial: view);

    expect(find.byKey(const ValueKey('winners-view')), findsOneWidget);
    expect(find.text('Game over · 5 matches'), findsOneWidget);
    expect(find.text('You win!'), findsOneWidget);
    expect(find.byKey(const ValueKey('winners-leave-button')), findsOneWidget);
    expect(game.rooms.actionCalls, isEmpty);
  });
}
