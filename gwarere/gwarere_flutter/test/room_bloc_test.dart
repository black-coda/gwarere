import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/features/lobby/bloc/room_bloc.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere_client/gwarere_client.dart';

import 'support/fakes.dart';

void main() {
  final host = player(userId: 'host-1', name: 'Ada', isHost: true);
  final guest = player(userId: 'guest-1', name: 'Tobi');
  final viewOne = roomView(players: [host], version: 0);
  final viewTwo = roomView(players: [host, guest], version: 1);
  final viewThree = roomView(players: [host, guest], version: 2);

  const create = RoomCreateRequested(
    name: 'Ada',
    gameId: 'npat',
    duplicatePoints: 5,
    character: 'ada',
  );
  const join = RoomJoinRequested(
    code: 'ABCD',
    name: 'Tobi',
    character: 'kofi',
  );

  RoomBloc buildBloc(FakeRoomRepository repository) => RoomBloc(
    repository: repository,
    initialReconnectDelay: const Duration(milliseconds: 5),
    maxReconnectDelay: const Duration(milliseconds: 20),
  );

  group('create', () {
    late FakeRoomRepository repository;
    late StreamController<RoomView> watch;

    blocTest<RoomBloc, RoomState>(
      'submits, opens the room and shows the first view',
      setUp: () {
        watch = StreamController<RoomView>();
        addTearDown(() => unawaited(watch.close()));
        repository = FakeRoomRepository(watchStreams: [watch.stream]);
      },
      build: () => buildBloc(repository),
      act: (bloc) {
        bloc.add(create);
        watch.add(viewOne);
      },
      wait: const Duration(milliseconds: 30),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
      ],
      verify: (_) {
        expect(repository.createCalls, [
          const CreateCall(
            name: 'Ada',
            gameId: 'npat',
            duplicatePoints: 5,
            character: 'ada',
          ),
        ]);
        expect(repository.watchCalls, [7]);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'shows the server message when a room cannot be made',
      setUp: () {
        repository = FakeRoomRepository(
          createError: const RoomRejected('Pick a name.'),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) => bloc.add(create),
      wait: const Duration(milliseconds: 20),
      expect: () => const [
        RoomSubmitting(),
        RoomActionFailed('Pick a name.'),
      ],
      verify: (_) {
        expect(repository.watchCalls, isEmpty);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'shows a plain message when the server cannot be reached',
      setUp: () {
        repository = FakeRoomRepository(
          createError: const RoomUnavailable(),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) => bloc.add(create),
      wait: const Duration(milliseconds: 20),
      expect: () => const [
        RoomSubmitting(),
        RoomActionFailed(RoomMessages.unreachable),
      ],
    );

    blocTest<RoomBloc, RoomState>(
      'shows a plain message for an unexpected failure',
      setUp: () {
        repository = FakeRoomRepository(createError: StateError('boom'));
      },
      build: () => buildBloc(repository),
      act: (bloc) => bloc.add(create),
      wait: const Duration(milliseconds: 20),
      expect: () => const [
        RoomSubmitting(),
        RoomActionFailed(RoomMessages.unexpected),
      ],
    );

    blocTest<RoomBloc, RoomState>(
      'clears a failure message when it is dismissed',
      setUp: () {
        repository = FakeRoomRepository(
          createError: const RoomRejected('Pick a name.'),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        await pumpUntil(() => bloc.state is RoomActionFailed);
        bloc.add(const RoomFailureDismissed());
      },
      wait: const Duration(milliseconds: 20),
      expect: () => const [
        RoomSubmitting(),
        RoomActionFailed('Pick a name.'),
        RoomIdle(),
      ],
    );
  });

  group('join', () {
    late FakeRoomRepository repository;
    late StreamController<RoomView> watch;

    blocTest<RoomBloc, RoomState>(
      'submits, opens the room and shows the first view',
      setUp: () {
        watch = StreamController<RoomView>();
        addTearDown(() => unawaited(watch.close()));
        repository = FakeRoomRepository(
          joinedRoomId: 7,
          watchStreams: [watch.stream],
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) {
        bloc.add(join);
        watch.add(viewTwo);
      },
      wait: const Duration(milliseconds: 30),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewTwo),
      ],
      verify: (_) {
        expect(repository.joinCalls, [
          const JoinCall(code: 'ABCD', name: 'Tobi', character: 'kofi'),
        ]);
        expect(repository.watchCalls, [7]);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'shows the friendly message for a wrong code',
      setUp: () {
        repository = FakeRoomRepository(
          joinError: const RoomRejected(
            'No room has this code. Check it and try again.',
            code: RoomErrorCode.roomNotFound,
          ),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) => bloc.add(join),
      wait: const Duration(milliseconds: 20),
      expect: () => const [
        RoomSubmitting(),
        RoomActionFailed('No room has this code. Check it and try again.'),
      ],
      verify: (_) {
        expect(repository.watchCalls, isEmpty);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'shows a connection message when the server cannot be reached',
      setUp: () {
        repository = FakeRoomRepository(joinError: const RoomUnavailable());
      },
      build: () => buildBloc(repository),
      act: (bloc) => bloc.add(join),
      wait: const Duration(milliseconds: 20),
      expect: () => const [
        RoomSubmitting(),
        RoomActionFailed(RoomMessages.unreachable),
      ],
    );
  });

  group('start game', () {
    late FakeRoomRepository repository;
    late StreamController<RoomView> watch;
    final playing = npatRoomView(
      players: [host, guest],
      view: npatView(),
      version: 2,
    );

    blocTest<RoomBloc, RoomState>(
      'asks the server once per slide and stops once the game is on',
      setUp: () {
        watch = StreamController<RoomView>();
        addTearDown(() => unawaited(watch.close()));
        repository = FakeRoomRepository(
          watchStreams: [watch.stream],
          startGameGate: Completer<void>(),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        watch.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        bloc.add(const RoomGameStartRequested());
        await pumpUntil(() => repository.startGameCalls.isNotEmpty);
        // A second slide while the first request is on its way is ignored.
        bloc.add(const RoomGameStartRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        repository.startGameGate!.complete();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        watch.add(playing);
        await pumpUntil(() {
          final state = bloc.state;
          return state is RoomLive && state.view.status == RoomStatus.playing;
        });
        bloc.add(const RoomGameStartRequested());
      },
      wait: const Duration(milliseconds: 30),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomLive(playing),
      ],
      verify: (_) {
        expect(repository.startGameCalls, [7]);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'shows the server reason when starting fails and can try again',
      setUp: () {
        watch = StreamController<RoomView>();
        addTearDown(() => unawaited(watch.close()));
        repository = FakeRoomRepository(
          watchStreams: [watch.stream],
          startGameError: const RoomRejected('Need one more player.'),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        watch.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        bloc.add(const RoomGameStartRequested());
        await pumpUntil(() {
          final state = bloc.state;
          return state is RoomLive && state.notice != null;
        });
        bloc.add(const RoomNoticeDismissed());
        await pumpUntil(() {
          final state = bloc.state;
          return state is RoomLive && state.notice == null;
        });
        repository.startGameError = null;
        bloc.add(const RoomGameStartRequested());
        await pumpUntil(() => repository.startGameCalls.length == 2);
      },
      wait: const Duration(milliseconds: 30),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomLive(viewOne, notice: 'Need one more player.'),
        RoomLive(viewOne),
      ],
      verify: (_) {
        expect(repository.startGameCalls, [7, 7]);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'shows a plain message when the start request cannot reach the server',
      setUp: () {
        watch = StreamController<RoomView>();
        addTearDown(() => unawaited(watch.close()));
        repository = FakeRoomRepository(
          watchStreams: [watch.stream],
          startGameError: StateError('offline'),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        watch.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        bloc.add(const RoomGameStartRequested());
        await pumpUntil(() {
          final state = bloc.state;
          return state is RoomLive && state.notice != null;
        });
      },
      wait: const Duration(milliseconds: 30),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomLive(viewOne, notice: RoomMessages.startFailed),
      ],
    );

    blocTest<RoomBloc, RoomState>(
      'ignores a start request outside a live lobby',
      setUp: () {
        repository = FakeRoomRepository();
      },
      build: () => buildBloc(repository),
      act: (bloc) => bloc.add(const RoomGameStartRequested()),
      wait: const Duration(milliseconds: 20),
      expect: () => const <RoomState>[],
      verify: (_) {
        expect(repository.startGameCalls, isEmpty);
      },
    );
  });

  group('watch and reconnect', () {
    late FakeRoomRepository repository;
    late StreamController<RoomView> first;
    late StreamController<RoomView> second;
    late StreamController<RoomView> third;

    blocTest<RoomBloc, RoomState>(
      'keeps the last view and reconnects when the stream drops',
      setUp: () {
        first = StreamController<RoomView>();
        second = StreamController<RoomView>();
        addTearDown(() => unawaited(first.close()));
        addTearDown(() => unawaited(second.close()));
        repository = FakeRoomRepository(
          watchStreams: [first.stream, second.stream],
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        first.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        first.addError(const RoomUnavailable());
        await first.close();
        second.add(viewTwo);
      },
      wait: const Duration(milliseconds: 80),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomReconnecting(7, last: viewOne),
        RoomLive(viewTwo),
      ],
      verify: (_) {
        expect(repository.watchCalls, [7, 7]);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'keeps waiting through another drop before the room returns',
      setUp: () {
        first = StreamController<RoomView>();
        second = StreamController<RoomView>();
        third = StreamController<RoomView>();
        addTearDown(() => unawaited(first.close()));
        addTearDown(() => unawaited(second.close()));
        addTearDown(() => unawaited(third.close()));
        repository = FakeRoomRepository(
          watchStreams: [first.stream, second.stream, third.stream],
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        first.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        first.addError(const RoomUnavailable());
        await first.close();
        await pumpUntil(() => repository.watchCalls.length >= 2);
        second.addError(const RoomUnavailable());
        await second.close();
        third.add(viewThree);
      },
      wait: const Duration(milliseconds: 120),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomReconnecting(7, last: viewOne),
        RoomLive(viewThree),
      ],
      verify: (_) {
        expect(repository.watchCalls, [7, 7, 7]);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'stops when the server says the room or membership is gone',
      setUp: () {
        first = StreamController<RoomView>();
        addTearDown(() => unawaited(first.close()));
        repository = FakeRoomRepository(watchStreams: [first.stream]);
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        first.add(viewOne);
        first.addError(
          const RoomRejected(
            'This room no longer exists.',
            code: RoomErrorCode.roomNotFound,
          ),
        );
        await first.close();
        await pumpUntil(() => bloc.state is RoomClosed);
        bloc.add(const RoomClosedDismissed());
      },
      wait: const Duration(milliseconds: 40),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomClosed('This room no longer exists.', last: viewOne),
        const RoomIdle(),
      ],
      verify: (_) {
        expect(repository.watchCalls, [7]);
      },
    );
  });

  group('leave', () {
    late FakeRoomRepository repository;
    late StreamController<RoomView> first;
    late StreamController<RoomView> second;

    setUp(() {
      first = StreamController<RoomView>();
      second = StreamController<RoomView>();
      addTearDown(() => unawaited(first.close()));
      addTearDown(() => unawaited(second.close()));
    });

    blocTest<RoomBloc, RoomState>(
      'stops watching, leaves and returns home without reconnecting',
      setUp: () {
        repository = FakeRoomRepository(watchStreams: [first.stream]);
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        first.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        bloc.add(const RoomLeftRequested());
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomLeaving(7, last: viewOne),
        const RoomIdle(),
      ],
      verify: (_) {
        expect(repository.leaveCalls, [7]);
        expect(repository.watchCalls, [7]);
        expect(first.hasListener, isFalse);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'returns home when the server says the player is already out',
      setUp: () {
        repository = FakeRoomRepository(
          watchStreams: [first.stream],
          leaveError: const RoomRejected('You are not in this room.'),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        first.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        bloc.add(const RoomLeftRequested());
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomLeaving(7, last: viewOne),
        const RoomIdle(),
      ],
      verify: (_) {
        expect(repository.leaveCalls, [7]);
        expect(repository.watchCalls, [7]);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'stays in the room, explains the failure and watches again',
      setUp: () {
        second.add(viewTwo);
        repository = FakeRoomRepository(
          watchStreams: [first.stream, second.stream],
          leaveError: const RoomUnavailable(),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        first.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        bloc.add(const RoomLeftRequested());
      },
      wait: const Duration(milliseconds: 80),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomLeaving(7, last: viewOne),
        RoomLive(viewOne, notice: RoomMessages.leaveFailed),
        RoomLive(viewTwo, notice: RoomMessages.leaveFailed),
      ],
      verify: (_) {
        expect(repository.leaveCalls, [7]);
        expect(repository.watchCalls, [7, 7]);
      },
    );

    blocTest<RoomBloc, RoomState>(
      'clears the leave notice when dismissed or when the next view comes',
      setUp: () {
        second.add(viewTwo);
        repository = FakeRoomRepository(
          watchStreams: [first.stream, second.stream],
          leaveError: const RoomUnavailable(),
        );
      },
      build: () => buildBloc(repository),
      act: (bloc) async {
        bloc.add(create);
        first.add(viewOne);
        await pumpUntil(() => bloc.state is RoomLive);
        bloc.add(const RoomLeftRequested());
        await pumpUntil(() {
          final state = bloc.state;
          return state is RoomLive && state.notice != null;
        });
        bloc.add(const RoomNoticeDismissed());
        await pumpUntil(() {
          final state = bloc.state;
          return state is RoomLive && state.notice == null;
        });
        second.add(viewThree);
      },
      wait: const Duration(milliseconds: 40),
      expect: () => [
        const RoomSubmitting(),
        const RoomConnecting(7),
        RoomLive(viewOne),
        RoomLeaving(7, last: viewOne),
        RoomLive(viewOne, notice: RoomMessages.leaveFailed),
        RoomLive(viewTwo, notice: RoomMessages.leaveFailed),
        RoomLive(viewTwo),
        RoomLive(viewThree),
      ],
    );
  });

  test('close wakes and stops a live watch', () async {
    final watch = StreamController<RoomView>();
    addTearDown(() => unawaited(watch.close()));
    final repository = FakeRoomRepository(watchStreams: [watch.stream]);
    final bloc = buildBloc(repository);
    bloc.add(create);
    watch.add(viewOne);
    await pumpUntil(() => bloc.state is RoomLive);

    await bloc.close().timeout(const Duration(seconds: 1));
    expect(bloc.state, isA<RoomLive>());
  });
}
