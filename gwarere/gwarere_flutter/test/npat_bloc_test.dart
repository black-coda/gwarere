import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/npat/bloc/npat_bloc.dart';
import 'package:gwarere/features/npat/npat_text.dart';
import 'package:gwarere_client/gwarere_client.dart';

import 'support/fakes.dart';

void main() {
  final view = npatView(letter: 'A');
  const other = 'guest-1';
  final answer = npatAnswer(
    authorId: other,
    category: NpatCategory.place,
    text: 'Alps',
  );

  NpatBloc build(FakeRoomRepository repository) {
    final bloc = NpatBloc(repository: repository, roomId: 7);
    addTearDown(bloc.close);
    bloc.syncRound(
      roundNumber: view.roundNumber,
      letter: view.letter,
      ownAnswers: view.ownAnswers,
    );
    return bloc;
  }

  test('resets the draft on a new round and restores own answers', () {
    final repo = FakeRoomRepository();
    final bloc = build(repo);
    bloc.setAnswer(NpatCategory.nameEntry, 'Ada');
    expect(bloc.state.name, 'Ada');

    bloc.syncRound(
      roundNumber: 2,
      letter: 'B',
      ownAnswers: NpatAnswers(
        name: 'Ben',
        place: 'Bath',
        animal: 'Bee',
        thing: 'Book',
      ),
    );
    expect(bloc.state.roundNumber, 2);
    expect(bloc.state.letter, 'B');
    expect(bloc.state.name, 'Ben');
    expect(bloc.state.place, 'Bath');
    expect(bloc.state.animal, 'Bee');
    expect(bloc.state.thing, 'Book');
    expect(bloc.state.submitted, isTrue);

    bloc.syncRound(roundNumber: 3, letter: 'C');
    expect(bloc.state.roundNumber, 3);
    expect(bloc.state.name, '');
    expect(bloc.state.submitted, isFalse);
  });

  test(
    'validates letter and length locally without calling the server',
    () async {
      final repo = FakeRoomRepository();
      final bloc = build(repo);
      bloc.setAnswer(NpatCategory.nameEntry, 'Bob');
      bloc.setAnswer(NpatCategory.place, 'A${'x' * 40}');

      final ok = await bloc.submit(view: view);

      expect(ok, isFalse);
      expect(repo.actionCalls, isEmpty);
      expect(bloc.state.submitted, isFalse);
      expect(
        bloc.state.fieldErrors[NpatCategory.nameEntry],
        'Must start with A.',
      );
      expect(
        bloc.state.fieldErrors[NpatCategory.place],
        'Keep it to $npatMaxAnswerLength characters or fewer.',
      );

      bloc.setAnswer(NpatCategory.nameEntry, 'Ada');
      expect(
        bloc.state.fieldErrors.containsKey(NpatCategory.nameEntry),
        isFalse,
      );
    },
  );

  test('cleans spaces and sends SubmitAnswers', () async {
    final repo = FakeRoomRepository();
    final bloc = build(repo);
    bloc.setAnswer(NpatCategory.nameEntry, '  Ada   Lovelace ');
    bloc.setAnswer(NpatCategory.place, 'Atlantis');
    bloc.setAnswer(NpatCategory.animal, 'Ant');
    bloc.setAnswer(NpatCategory.thing, 'Apple');

    final ok = await bloc.submit(view: view);

    expect(ok, isTrue);
    expect(repo.actionCalls, hasLength(1));
    expect(repo.actionCalls.single.roomId, 7);
    final sent = repo.actionCalls.single.action as SubmitAnswers;
    expect(sent.name, 'Ada Lovelace');
    expect(sent.place, 'Atlantis');
    expect(sent.animal, 'Ant');
    expect(sent.thing, 'Apple');
    expect(bloc.state.submitted, isTrue);
    expect(bloc.state.sending, isFalse);
  });

  test('ignores a second submit while one is in flight', () async {
    final gate = Completer<void>();
    final repo = FakeRoomRepository(actGate: gate);
    final bloc = build(repo);
    bloc.setAnswer(NpatCategory.nameEntry, 'Ada');

    final first = bloc.submit(view: view);
    expect(bloc.state.sending, isTrue);
    final second = await bloc.submit(view: view);
    expect(second, isFalse);
    expect(repo.actionCalls, hasLength(1));

    gate.complete();
    expect(await first, isTrue);
    expect(bloc.state.submitted, isTrue);
  });

  test('reports a failed submit and clears the error on demand', () async {
    final repo = FakeRoomRepository(
      actError: const RoomRejected('Round already ended.'),
    );
    final bloc = build(repo);
    bloc.setAnswer(NpatCategory.nameEntry, 'Ada');

    expect(await bloc.submit(view: view), isFalse);
    expect(bloc.state.submitted, isFalse);
    expect(bloc.state.actionError, 'Round already ended.');

    bloc.clearError();
    expect(bloc.state.actionError, isNull);

    repo.actError = StateError('offline');
    expect(await bloc.submit(view: view), isFalse);
    expect(bloc.state.actionError, RoomMessages.actionFailed);
  });

  test(
    'timeout sends valid answers and blanks malformed fields quietly',
    () async {
      final repo = FakeRoomRepository(
        actError: const RoomUnavailable(),
      );
      final bloc = build(repo);
      bloc.setAnswer(NpatCategory.nameEntry, 'Ant');
      bloc.setAnswer(NpatCategory.place, 'Bob');
      bloc.setAnswer(NpatCategory.animal, 'A${'x' * 40}');
      bloc.setAnswer(NpatCategory.thing, '  Apple  ');

      final ok = await bloc.submit(view: view, silent: true);

      expect(ok, isFalse);
      final sent = repo.actionCalls.single.action as SubmitAnswers;
      expect(sent.name, 'Ant');
      expect(sent.place, '');
      expect(sent.animal, '');
      expect(sent.thing, 'Apple');
      expect(bloc.state.actionError, isNull);
      expect(bloc.state.sending, isFalse);
    },
  );

  test('ignores a reply that arrives after the round changed', () async {
    final gate = Completer<void>();
    final repo = FakeRoomRepository(actGate: gate);
    final bloc = build(repo);
    bloc.setAnswer(NpatCategory.nameEntry, 'Ada');

    final pending = bloc.submit(view: view);
    bloc.syncRound(roundNumber: 2, letter: 'B');
    gate.complete();
    expect(await pending, isTrue);

    expect(bloc.state.roundNumber, 2);
    expect(bloc.state.submitted, isFalse);
    expect(bloc.state.name, '');
  });

  test('sends votes with the author, category and choice', () async {
    final repo = FakeRoomRepository();
    final bloc = build(repo);

    expect(await bloc.vote(answer, true), isTrue);
    final sent = repo.actionCalls.single.action as VoteAnswer;
    expect(sent.authorId, other);
    expect(sent.category, NpatCategory.place);
    expect(sent.reject, isTrue);
    expect(bloc.state.sending, isFalse);

    repo.actError = const RoomRejected('You already finished.');
    expect(await bloc.vote(answer, false), isFalse);
    expect(bloc.state.actionError, 'You already finished.');
  });

  test('guards votes while another action is in flight', () async {
    final gate = Completer<void>();
    final repo = FakeRoomRepository(actGate: gate);
    final bloc = build(repo);

    final first = bloc.vote(answer, true);
    expect(await bloc.vote(answer, false), isFalse);
    expect(repo.actionCalls, hasLength(1));
    gate.complete();
    expect(await first, isTrue);
  });

  test('sends FinishReview and reports failures', () async {
    final repo = FakeRoomRepository();
    final bloc = build(repo);

    expect(await bloc.finishReview(), isTrue);
    expect(repo.actionCalls.single.action, isA<FinishReview>());
    expect(bloc.state.actionError, isNull);

    repo.actError = const RoomRejected('Review is closed.');
    expect(await bloc.finishReview(), isFalse);
    expect(bloc.state.actionError, 'Review is closed.');
  });

  test('asks the server for the next round and maps errors', () async {
    final repo = FakeRoomRepository();
    final bloc = build(repo);

    expect(await bloc.nextRound(), isTrue);
    expect(repo.nextRoundCalls, [7]);
    expect(bloc.state.sending, isFalse);

    repo.nextRoundError = const RoomUnavailable();
    expect(await bloc.nextRound(), isFalse);
    expect(bloc.state.actionError, RoomMessages.unreachable);

    repo.nextRoundError = StateError('offline');
    expect(await bloc.nextRound(), isFalse);
    expect(bloc.state.actionError, RoomMessages.nextRoundFailed);

    repo.nextRoundError = const RoomRejected('The game is over.');
    expect(await bloc.nextRound(), isFalse);
    expect(bloc.state.actionError, 'The game is over.');
  });
}
