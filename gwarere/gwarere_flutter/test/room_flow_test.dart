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
import 'package:gwarere/ui/g_buttons.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:gwarere/ui/sticker_avatar.dart';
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

Future<void> _pumpSignedIn(
  WidgetTester tester, {
  required FakeRoomRepository rooms,
  String userId = 'user-1',
  String name = 'Ada',
  String character = 'ada',
  LobbyTourStore? lobbyTourStore,
  Size size = const Size(800, 1400),
  double textScale = 1,
}) async {
  final cubit = SessionCubit(
    repository: FakeSessionRepository(storedUserId: userId),
    nameStore: InMemoryPlayerNameStore({userId: name}),
    characterStore: InMemoryPlayerCharacterStore({userId: character}),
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
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: SessionGate(
          roomRepository: rooms,
          lobbyTourStore: lobbyTourStore ?? InMemoryLobbyTourStore(),
        ),
      ),
    ),
  );
  await settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settle(tester);
}

Future<void> _slide(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  final rect = tester.getRect(finder);
  await tester.dragFrom(
    Offset(rect.left + 32, rect.center.dy),
    Offset(rect.width, 0),
  );
  await settle(tester);
}

/// Taps a wobbo WorkButton and waits only for its 0.35 s wind-up, so the
/// caller can observe the request while it is in flight.
Future<void> _tapWork(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 400));
}

PlayerView _host({String userId = 'user-1', String name = 'Ada'}) =>
    player(userId: userId, name: name, isHost: true);

Finder _playerKey(String userId) => find.byKey(ValueKey('player-$userId'));

StickerAvatar _sticker(WidgetTester tester, String userId) =>
    tester.widget<StickerAvatar>(_playerKey(userId));

void main() {
  setUpAll(loadGameCharacters);
  final hostPlayer = _host();
  final guestPlayer = player(userId: 'guest-1', name: 'Tobi');
  final aloneView = roomView(
    hostId: 'user-1',
    players: [hostPlayer],
    version: 0,
  );
  final togetherView = roomView(
    hostId: 'user-1',
    players: [hostPlayer, guestPlayer],
    version: 1,
  );

  testWidgets('creates a room and opens the lobby for one player', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final gate = Completer<void>();
    final rooms = FakeRoomRepository(
      watchStreams: [watch.stream],
      createGate: gate,
    );
    watch.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tapWork(tester, find.text('Create room'));

    // While busy the WorkButton hides its label; a second tap is ignored.
    expect(rooms.createCalls, hasLength(1));
    expect(find.text('Create room'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('create-room-button')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(rooms.createCalls, hasLength(1));

    gate.complete();
    await settle(tester);

    expect(rooms.createCalls, [
      const CreateCall(
        name: 'Ada',
        gameId: 'npat',
        duplicatePoints: 5,
        character: 'ada',
      ),
    ]);
    expect(rooms.watchCalls, [7]);
    expect(find.text('Lobby'), findsOneWidget);
    expect(find.text('ABCD'), findsOneWidget);
    expect(find.text('1 player is in'), findsOneWidget);
    expect(find.text('You, host'), findsOneWidget);
    expect(find.text('Invite a friend'), findsOneWidget);
    expect(find.text('Duplicate answers'), findsOneWidget);
    expect(find.text('+5 points'), findsOneWidget);
    expect(find.text('Start round'), findsOneWidget);
    expect(_playerKey('user-1'), findsOneWidget);
    expect(_sticker(tester, 'user-1').name, 'Ada');
    expect(_sticker(tester, 'user-1').isHost, isTrue);
    expect(_sticker(tester, 'user-1').isYou, isTrue);

    // With one player the start slide is disabled.
    expect(
      tester.widget<GSlideButton>(find.byType(GSlideButton)).onDone,
      isNull,
    );
    await _tap(tester, find.text('Start round'));
    expect(rooms.startGameCalls, isEmpty);
    expect(find.text('Invite at least one friend to start.'), findsOneWidget);
    expect(find.text('Lobby'), findsOneWidget);
  });

  testWidgets('host and guest see every player\'s chosen character', (
    tester,
  ) async {
    final hostWatch = StreamController<RoomView>();
    final hostRooms = FakeRoomRepository(watchStreams: [hostWatch.stream]);
    final hostAda = player(
      userId: 'user-1',
      name: 'Ada',
      character: 'zoe',
      isHost: true,
    );
    final guestTobi = player(
      userId: 'guest-1',
      name: 'Tobi',
      character: 'kofi',
    );
    final sharedView = roomView(
      hostId: 'user-1',
      players: [hostAda, guestTobi],
      version: 1,
    );
    hostWatch.add(sharedView);

    await _pumpSignedIn(tester, rooms: hostRooms, character: 'zoe');
    await _tap(tester, find.text('Create room'));
    expect(_sticker(tester, 'user-1').character, 'zoe');
    expect(_sticker(tester, 'guest-1').character, 'kofi');
    expect(
      hostRooms.createCalls.single,
      const CreateCall(
        name: 'Ada',
        gameId: 'npat',
        duplicatePoints: 5,
        character: 'zoe',
      ),
    );

    hostWatch.close();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    final guestWatch = StreamController<RoomView>();
    final guestRooms = FakeRoomRepository(
      watchStreams: [guestWatch.stream],
    );
    guestWatch.add(sharedView);
    await _pumpSignedIn(
      tester,
      rooms: guestRooms,
      userId: 'guest-1',
      name: 'Tobi',
      character: 'kofi',
    );
    await _tap(tester, find.text('Join room'));
    await tester.enterText(find.byType(TextField), 'ABCD');
    await settle(tester, total: const Duration(milliseconds: 300));
    await _tap(tester, find.text('Join room'));

    expect(_sticker(tester, 'user-1').character, 'zoe');
    expect(_sticker(tester, 'guest-1').character, 'kofi');
    expect(
      guestRooms.joinCalls.single,
      const JoinCall(code: 'ABCD', name: 'Tobi', character: 'kofi'),
    );
  });

  testWidgets('shows why a room could not be created and lets you retry', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(
      watchStreams: [watch.stream],
      createError: const RoomRejected(
        'Could not create the room. Try again.',
      ),
    );
    watch.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));

    expect(find.text('Could not create the room. Try again.'), findsOneWidget);
    expect(find.text('Create room'), findsOneWidget);

    rooms.createError = null;
    await _tap(tester, find.text('Create room'));

    expect(find.text('Lobby'), findsOneWidget);
    expect(find.text('ABCD'), findsOneWidget);
    expect(rooms.createCalls, hasLength(2));
  });

  testWidgets('host slides Start round and enters the NPAT game', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    watch.add(togetherView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));
    expect(find.text('Lobby'), findsOneWidget);

    await _slide(tester, find.byKey(const ValueKey('start-round-button')));
    expect(rooms.startGameCalls, [7]);
    expect(find.text('Lobby'), findsOneWidget);

    watch.add(
      npatRoomView(
        players: [hostPlayer, guestPlayer],
        view: npatView(letter: 'A'),
        secondsLeft: 90,
        version: 2,
      ),
    );
    await settle(tester);

    expect(find.byKey(const ValueKey('letter-tile')), findsOneWidget);
    expect(find.text('ROOM ABCD'), findsOneWidget);
    expect(find.text('Lobby'), findsNothing);
  });

  testWidgets('shows why Start round failed and lets the host try again', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(
      watchStreams: [watch.stream],
      startGameError: const RoomRejected('Everyone must be connected.'),
    );
    watch.add(togetherView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));
    await _slide(tester, find.byKey(const ValueKey('start-round-button')));

    expect(rooms.startGameCalls, [7]);
    expect(find.text('Everyone must be connected.'), findsOneWidget);
    expect(find.text('Lobby'), findsOneWidget);

    await _tap(tester, find.byTooltip('Dismiss'));
    expect(find.text('Everyone must be connected.'), findsNothing);
    rooms.startGameError = null;
    await _slide(tester, find.byKey(const ValueKey('start-round-button')));
    expect(rooms.startGameCalls, [7, 7]);
  });

  testWidgets('shows the one-player hint until a second player joins', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    watch.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));
    expect(find.text('Invite a friend'), findsOneWidget);

    watch.add(togetherView);
    await settle(tester);

    expect(find.text('Invite a friend'), findsNothing);
    // The room header and the liquid banner both say two players are in.
    expect(find.text('2 players are in'), findsNWidgets(2));
    expect(_sticker(tester, 'guest-1').name, 'Tobi');
    expect(find.text('Slide to start when everyone is ready.'), findsOneWidget);
    // A liquid banner announces the player who just walked in, then leaves.
    expect(find.text('Tobi is in'), findsOneWidget);
    await settle(tester, total: const Duration(seconds: 5));
    expect(find.text('Tobi is in'), findsNothing);
    expect(find.text('2 players are in'), findsOneWidget);
  });

  testWidgets('joins by code, clears a wrong code and tells the new host', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(
      joinedRoomId: 7,
      watchStreams: [watch.stream],
      joinError: const RoomRejected(
        'No room has this code. Check it and try again.',
        code: RoomErrorCode.roomNotFound,
      ),
    );
    final hostAda = player(userId: 'host-1', name: 'Ada', isHost: true);
    final guestTobi = guestPlayer;
    final firstView = roomView(
      hostId: 'host-1',
      players: [hostAda, guestTobi],
      version: 0,
    );
    final newHostView = roomView(
      hostId: 'guest-1',
      players: [
        player(userId: 'guest-1', name: 'Tobi', isHost: true),
      ],
      version: 1,
    );

    await _pumpSignedIn(
      tester,
      rooms: rooms,
      userId: 'guest-1',
      name: 'Tobi',
    );
    await _tap(tester, find.text('Join room'));
    expect(find.text('Join a room'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ZZZZ');
    await settle(tester);
    await _tap(tester, find.text('Join room'));

    expect(
      find.text('No room has this code. Check it and try again.'),
      findsOneWidget,
    );
    expect(rooms.joinCalls, [
      const JoinCall(code: 'ZZZZ', name: 'Tobi', character: 'ada'),
    ]);

    rooms.joinError = null;
    await tester.enterText(find.byType(TextField), 'ab cd');
    await settle(tester, total: const Duration(milliseconds: 300));
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'ABCD');

    final gate = Completer<void>();
    rooms.joinGate = gate;
    await _tapWork(tester, find.byKey(const ValueKey('join-room-button')));
    expect(rooms.joinCalls, hasLength(2));
    expect(find.text('Join room'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('join-room-button')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(rooms.joinCalls, hasLength(2));

    rooms.joinGate = null;
    watch.add(firstView);
    gate.complete();
    await settle(tester);

    expect(find.text('Lobby'), findsOneWidget);
    expect(find.text('Waiting for Ada to start.'), findsOneWidget);
    expect(find.text('Start round'), findsNothing);
    expect(_sticker(tester, 'guest-1').name, 'Tobi');

    watch.add(newHostView);
    await settle(tester);

    expect(find.text('You are the host now.'), findsOneWidget);
    expect(find.text('Start round'), findsOneWidget);
    expect(find.text('Invite a friend'), findsOneWidget);
  });

  testWidgets('explains a wrong-length code without calling the server', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    await _pumpSignedIn(tester, rooms: rooms);

    await _tap(tester, find.text('Join room'));
    final joinButton = find.byType(GWorkButton);
    expect(tester.widget<GWorkButton>(joinButton).onTap, isNull);
    await tester.tap(joinButton);
    await settle(tester);
    expect(rooms.joinCalls, isEmpty);

    await tester.enterText(find.byType(TextField), 'AB');
    await settle(tester, total: const Duration(milliseconds: 300));
    expect(find.text('Enter the 4-letter room code.'), findsOneWidget);
    expect(tester.widget<GWorkButton>(joinButton).onTap, isNull);
  });

  testWidgets('asks before leaving and Stay keeps the room', (tester) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    watch.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));

    await _tap(tester, find.text('Leave room'));
    expect(find.text('Leave the room?'), findsOneWidget);
    expect(find.text('Stay'), findsOneWidget);
    await _tap(tester, find.text('Stay'));

    expect(find.text('Leave the room?'), findsNothing);
    expect(find.text('Lobby'), findsOneWidget);
    expect(rooms.leaveCalls, isEmpty);
  });

  testWidgets('the back button asks before leaving and Leave goes home', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    watch.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));

    await _tap(tester, find.byTooltip('Back'));

    expect(find.text('Leave the room?'), findsOneWidget);
    expect(find.text('Stay'), findsOneWidget);
    await _tap(tester, find.text('Leave'));

    expect(rooms.leaveCalls, [7]);
    expect(find.text('Create room'), findsOneWidget);
    expect(find.text('Playing as Ada'), findsOneWidget);
  });

  testWidgets('the back button is off while the room reconnects', (
    tester,
  ) async {
    final first = StreamController<RoomView>();
    final second = StreamController<RoomView>();
    final rooms = FakeRoomRepository(
      watchStreams: [first.stream, second.stream],
    );
    first.add(aloneView);
    second.add(togetherView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));

    first.addError(const RoomUnavailable());
    await first.close();
    await settle(tester, total: const Duration(milliseconds: 400));

    // Reconnecting has nothing to leave yet, so the button does nothing.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester, total: const Duration(milliseconds: 300));
    expect(find.text('Leave the room?'), findsNothing);
    expect(rooms.leaveCalls, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    await settle(tester, total: const Duration(seconds: 5));

    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Leave the room?'), findsOneWidget);
    await _tap(tester, find.text('Stay'));
    expect(rooms.leaveCalls, isEmpty);
  });

  testWidgets('reconnecting keeps the lobby, disables leaving and resumes', (
    tester,
  ) async {
    final first = StreamController<RoomView>();
    final second = StreamController<RoomView>();
    final rooms = FakeRoomRepository(
      watchStreams: [first.stream, second.stream],
    );
    first.add(aloneView);
    second.add(togetherView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));
    expect(find.text('Invite a friend'), findsOneWidget);

    first.addError(const RoomUnavailable());
    await first.close();
    await settle(tester, total: const Duration(milliseconds: 400));

    // The banner plus the in-screen note both say Reconnecting.
    expect(find.text('Reconnecting'), findsNWidgets(2));
    expect(find.text('ABCD'), findsOneWidget);
    expect(find.text('Invite a friend'), findsOneWidget);
    expect(_sticker(tester, 'user-1').mood, CharacterMood.asleep);

    await tester.tap(find.text('Leave room'));
    await settle(tester, total: const Duration(milliseconds: 300));
    expect(rooms.leaveCalls, isEmpty);
    expect(find.text('Leave the room?'), findsNothing);
    expect(find.text('Reconnecting'), findsNWidgets(2));

    await tester.pump(const Duration(seconds: 1));
    await settle(tester, total: const Duration(seconds: 5));

    expect(find.text('Reconnecting'), findsNothing);
    expect(_sticker(tester, 'guest-1').name, 'Tobi');
    expect(_sticker(tester, 'user-1').mood, isNot(CharacterMood.asleep));
    expect(rooms.watchCalls, [7, 7]);

    await _tap(tester, find.text('Leave room'));
    expect(find.text('Leave the room?'), findsOneWidget);
    await _tap(tester, find.text('Leave'));

    expect(rooms.leaveCalls, [7]);
    expect(find.text('Create room'), findsOneWidget);
    expect(find.text('Playing as Ada'), findsOneWidget);
  });

  testWidgets('shows No connection when the room drops before any view', (
    tester,
  ) async {
    final first = StreamController<RoomView>();
    final second = StreamController<RoomView>();
    final rooms = FakeRoomRepository(
      watchStreams: [first.stream, second.stream],
    );
    second.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));
    first.addError(const RoomUnavailable());
    await first.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('Reconnecting…'), findsOneWidget);

    await settle(tester, total: const Duration(seconds: 5));
    expect(find.text('Lobby'), findsOneWidget);
    expect(find.text('ABCD'), findsOneWidget);
  });

  testWidgets('shows Leaving while the leave request is in flight', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final gate = Completer<void>();
    final rooms = FakeRoomRepository(
      watchStreams: [watch.stream],
      leaveGate: gate,
    );
    watch.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));

    await _tap(tester, find.text('Leave room'));
    expect(find.text('Leave the room?'), findsOneWidget);
    await _tap(tester, find.text('Leave'));

    expect(find.text('Leaving room…'), findsOneWidget);
    expect(find.text('Lobby'), findsOneWidget);

    gate.complete();
    await settle(tester);

    expect(find.text('Create room'), findsOneWidget);
    expect(rooms.leaveCalls, [7]);
  });

  testWidgets('keeps the lobby and explains when leaving fails', (
    tester,
  ) async {
    final first = StreamController<RoomView>();
    final second = StreamController<RoomView>();
    final rooms = FakeRoomRepository(
      watchStreams: [first.stream, second.stream],
      leaveError: const RoomUnavailable(),
    );
    first.add(aloneView);
    second.add(togetherView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));

    await _tap(tester, find.text('Leave room'));
    await _tap(tester, find.text('Leave'));

    expect(find.text('Lobby'), findsOneWidget);
    expect(find.text(RoomMessages.leaveFailed), findsOneWidget);
    expect(_sticker(tester, 'guest-1').name, 'Tobi');
    expect(rooms.watchCalls, [7, 7]);

    await _tap(tester, find.byTooltip('Dismiss'));
    expect(find.text(RoomMessages.leaveFailed), findsNothing);
    await settle(tester, total: const Duration(seconds: 5));
  });

  testWidgets('explains when the server says the room is gone', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    watch.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));

    watch.addError(
      const RoomRejected(
        'This room no longer exists.',
        code: RoomErrorCode.roomNotFound,
      ),
    );
    await watch.close();
    await settle(tester);

    expect(find.text('This room no longer exists.'), findsOneWidget);
    expect(find.text('The host may have closed the room.'), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);

    await _tap(tester, find.text('Back to home'));

    expect(find.text('Create room'), findsOneWidget);
  });

  testWidgets('host leaving gives the guest the host controls and a note', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    final firstView = roomView(
      hostId: 'host-1',
      players: [
        player(userId: 'host-1', name: 'Ada', isHost: true),
        player(userId: 'user-1', name: 'Ada'),
      ],
      version: 0,
    );
    final newHostView = roomView(
      hostId: 'user-1',
      players: [player(userId: 'user-1', name: 'Ada', isHost: true)],
      version: 1,
    );
    watch.add(firstView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Join room'));
    await tester.enterText(find.byType(TextField), 'ABCD');
    await settle(tester, total: const Duration(milliseconds: 300));
    await _tap(tester, find.text('Join room'));

    watch.add(newHostView);
    await settle(tester);
    expect(find.text('You are the host now.'), findsOneWidget);

    await _tap(tester, find.byTooltip('Dismiss'));
    expect(find.text('You are the host now.'), findsNothing);
    expect(find.text('Start round'), findsOneWidget);
  });

  testWidgets('first visit to the lobby shows the tour and remembers it', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    final tourStore = InMemoryLobbyTourStore(seenByDefault: false);
    watch.add(aloneView);

    await _pumpSignedIn(
      tester,
      rooms: rooms,
      lobbyTourStore: tourStore,
    );
    await _tap(tester, find.text('Create room'));

    expect(find.text('Share the room code'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('next')));
    expect(find.text('Your party'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('next')));
    expect(find.text('Leaving the room'), findsOneWidget);
    await _tap(tester, find.text('Got it'));

    expect(find.text('Leaving the room'), findsNothing);
    expect(await tourStore.seen('user-1'), isTrue);
    expect(tourStore.markSeenCalls, 1);
  });

  testWidgets('skipping the tour also remembers it', (tester) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    final tourStore = InMemoryLobbyTourStore(seenByDefault: false);
    watch.add(aloneView);

    await _pumpSignedIn(
      tester,
      rooms: rooms,
      lobbyTourStore: tourStore,
    );
    await _tap(tester, find.text('Create room'));
    expect(find.text('Share the room code'), findsOneWidget);

    await _tap(tester, find.text('Skip'));
    expect(find.text('Share the room code'), findsNothing);
    expect(await tourStore.seen('user-1'), isTrue);
  });

  testWidgets('tapping a sticker sends a reaction and it fades away', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    watch.add(aloneView);

    await _pumpSignedIn(tester, rooms: rooms);
    await _tap(tester, find.text('Create room'));

    await tester.tap(_playerKey('user-1'));
    await tester.pump();
    expect(find.text('Hey!'), findsOneWidget);

    // A second tap inside the one-second cooldown is ignored.
    await tester.tap(_playerKey('user-1'));
    await tester.pump();
    expect(find.text('Hey!'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.text('Hey!'), findsNothing);
  });

  testWidgets('fits Home and the lobby at 200% text on a small phone', (
    tester,
  ) async {
    final watch = StreamController<RoomView>();
    final rooms = FakeRoomRepository(watchStreams: [watch.stream]);
    watch.add(aloneView);

    await _pumpSignedIn(
      tester,
      rooms: rooms,
      size: const Size(360, 800),
      textScale: 2,
    );
    expect(find.text('Playing as Ada'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _tap(tester, find.text('Create room'));

    expect(find.byType(LobbyScreen), findsOneWidget);
    expect(find.text('Invite a friend'), findsOneWidget);
    expect(tester.takeException(), isNull);

    watch.add(togetherView);
    await settle(tester);
    expect(find.text('Slide to start when everyone is ready.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await settle(tester, total: const Duration(seconds: 5));
  });
}
