import 'dart:math';

import '../../generated/protocol.dart';
import '../game_engine.dart';
import 'npat_rules.dart';
import 'npat_state.dart';

/// Name Place Animal Thing: write four answers starting with the drawn
/// letter, vote out doubtful ones, then score.
///
/// Scoring per answer: blank or rejected 0, unique 10, shared
/// `duplicatePoints` (5, 0 or -5). The server draws a fresh letter each round
/// from the ones the room has not used yet.
class NpatEngine implements GameEngine<NpatState> {
  NpatEngine({
    this.answeringDuration = NpatRules.answeringTime,
    this.reviewDuration = NpatRules.reviewTime,
    this.totalRounds = NpatRules.roundsPerGame,
  });

  final Duration answeringDuration;
  final Duration reviewDuration;
  final int totalRounds;

  @override
  String get id => NpatRules.gameId;

  @override
  int get minPlayers => NpatRules.minPlayers;

  // The server's countdown is fixed time, not inactivity: players may
  // keep submitting until it runs out without ever pushing it back.
  @override
  bool get restartsDeadlineOnAction => false;

  // A player leaving changes nothing for Name Place Animal Thing: their
  // answers stay on the board and the vote simply loses a voter.
  @override
  NpatState onPlayerLeft(NpatState state, String playerId) => state;

  @override
  NpatState start(GameContext context) {
    _requireEnoughPlayers(context.playerIds.length);
    final letter = _pickLetter(const [], context.random);
    return NpatState(
      roundNumber: 1,
      letter: letter,
      usedLetters: [letter],
      phase: NpatPhase.answering,
      playerIds: List.unmodifiable(context.playerIds),
      duplicatePoints: context.duplicatePoints,
      answers: const {},
      submitOrder: const [],
      votes: const {},
      reviewDone: const {},
      roundPoints: const {},
    );
  }

  @override
  NpatState nextRound(NpatState state, GameContext context) {
    if (state.phase != NpatPhase.results) {
      throw const GameRuleException('Finish the current round first.');
    }
    if (state.roundNumber >= totalRounds) {
      throw const GameRuleException('The game is over.');
    }
    _requireEnoughPlayers(context.playerIds.length);
    final letter = _pickLetter(state.usedLetters, context.random);
    return NpatState(
      roundNumber: state.roundNumber + 1,
      letter: letter,
      usedLetters: List.unmodifiable([...state.usedLetters, letter]),
      phase: NpatPhase.answering,
      playerIds: List.unmodifiable(context.playerIds),
      duplicatePoints: context.duplicatePoints,
      answers: const {},
      submitOrder: const [],
      votes: const {},
      reviewDone: const {},
      roundPoints: const {},
    );
  }

  @override
  NpatState apply(NpatState state, String playerId, PlayerAction action) {
    if (!state.playerIds.contains(playerId)) {
      throw const GameRuleException('You are not in this round.');
    }
    return switch (action) {
      SubmitAnswers() => _submit(state, playerId, action),
      VoteAnswer() => _vote(state, playerId, action),
      FinishReview() => _finishReview(state, playerId),
      _ => throw const GameRuleException(
        'That move does not belong to this game.',
      ),
    };
  }

  NpatState _submit(NpatState state, String playerId, SubmitAnswers action) {
    if (state.phase != NpatPhase.answering) {
      throw const GameRuleException('Answers are closed for this round.');
    }

    final answers = NpatAnswers(
      name: _cleanAnswer(action.name, state.letter),
      place: _cleanAnswer(action.place, state.letter),
      animal: _cleanAnswer(action.animal, state.letter),
      thing: _cleanAnswer(action.thing, state.letter),
    );

    final nextAnswers = {...state.answers, playerId: answers};
    final nextSubmitOrder = state.submitOrder.contains(playerId)
        ? state.submitOrder
        : [...state.submitOrder, playerId];

    // Once everyone has sent their answers the round moves straight to
    // review instead of waiting out the clock.
    final everyoneSubmitted = state.playerIds.every(nextAnswers.containsKey);
    return state.copyWith(
      answers: Map.unmodifiable(nextAnswers),
      submitOrder: List.unmodifiable(nextSubmitOrder),
      phase: everyoneSubmitted ? NpatPhase.review : state.phase,
      reviewDone: everyoneSubmitted ? const {} : state.reviewDone,
      votes: everyoneSubmitted ? const {} : state.votes,
    );
  }

  String _cleanAnswer(String raw, String letter) {
    final text = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return '';
    if (text.runes.length > NpatRules.maxAnswerLength) {
      throw GameRuleException(
        'Keep each answer to ${NpatRules.maxAnswerLength} characters or fewer.',
      );
    }
    final first = String.fromCharCode(text.runes.first).toUpperCase();
    if (first != letter.toUpperCase()) {
      throw GameRuleException('Answers must start with $letter.');
    }
    return text;
  }

  NpatState _vote(NpatState state, String playerId, VoteAnswer action) {
    if (state.phase != NpatPhase.review) {
      throw const GameRuleException('Voting is only open during review.');
    }
    if (playerId == action.authorId) {
      throw const GameRuleException('You cannot vote on your own answer.');
    }
    if (state.reviewDone.contains(playerId)) {
      throw const GameRuleException('You have already finished reviewing.');
    }
    if (!state.playerIds.contains(action.authorId)) {
      throw const GameRuleException('That answer is not on the board.');
    }
    final answer = _answerText(state, action.authorId, action.category);
    if (answer.isEmpty) {
      throw const GameRuleException('That answer is not on the board.');
    }

    final nextVotes = <String, Map<String, Map<NpatCategory, bool>>>{
      for (final voter in state.votes.entries)
        voter.key: {
          for (final author in voter.value.entries)
            author.key: Map.unmodifiable(author.value),
        },
    };
    final byAuthor = <String, Map<NpatCategory, bool>>{
      ...?nextVotes[playerId],
    };
    final byCategory = <NpatCategory, bool>{...?byAuthor[action.authorId]};
    byCategory[action.category] = action.reject;
    byAuthor[action.authorId] = Map.unmodifiable(byCategory);
    nextVotes[playerId] = Map.unmodifiable(byAuthor);

    return state.copyWith(
      votes: Map.unmodifiable(nextVotes),
    );
  }

  NpatState _finishReview(NpatState state, String playerId) {
    if (state.phase != NpatPhase.review) {
      throw const GameRuleException('There is no review to finish.');
    }
    if (state.reviewDone.contains(playerId)) return state;

    final reviewDone = {...state.reviewDone, playerId};
    final everyoneDone = state.playerIds.every(reviewDone.contains);
    if (!everyoneDone) {
      return state.copyWith(reviewDone: Set.unmodifiable(reviewDone));
    }

    final finished = state.copyWith(
      reviewDone: Set.unmodifiable(reviewDone),
    );
    return _toResults(finished);
  }

  @override
  NpatState onTimeout(NpatState state) {
    switch (state.phase) {
      case NpatPhase.answering:
        return state.copyWith(
          phase: NpatPhase.review,
          reviewDone: const {},
          votes: const {},
        );
      case NpatPhase.review:
        return _toResults(state);
      case NpatPhase.results:
        return state;
    }
  }

  NpatState _toResults(NpatState state) {
    if (state.phase == NpatPhase.results) return state;
    final scored = state.copyWith(phase: NpatPhase.results);
    final table = _scoreTable(scored);
    return scored.copyWith(roundPoints: Map.unmodifiable(table.roundPoints));
  }

  @override
  NpatView viewFor(NpatState state, String playerId) {
    final threshold = _votesToReject(state);
    final answers = <NpatAnswerView>[];
    final phase = state.phase;

    if (phase != NpatPhase.answering) {
      final table = phase == NpatPhase.results ? _scoreTable(state) : null;
      for (final author in state.playerIds) {
        for (final category in NpatCategory.values) {
          final text = _answerText(state, author, category);
          final blank = text.isEmpty;
          final rejected = !blank && _isRejected(state, author, category);
          final cell = table?.cellFor(author, category);
          answers.add(
            NpatAnswerView(
              authorId: author,
              category: category,
              text: text,
              status:
                  cell?.status ??
                  (blank
                      ? NpatAnswerStatus.blank
                      : rejected
                      ? NpatAnswerStatus.rejected
                      : NpatAnswerStatus.pending),
              rejectVotes: _rejectVotes(state, author, category),
              yourVote: state.votes[playerId]?[author]?[category] ?? false,
              points: cell?.points,
            ),
          );
        }
      }
    }

    final done = switch (phase) {
      NpatPhase.answering => state.submitOrder,
      NpatPhase.review => [
        for (final id in state.playerIds)
          if (state.reviewDone.contains(id)) id,
      ],
      NpatPhase.results => const <String>[],
    };

    return NpatView(
      roundNumber: state.roundNumber,
      totalRounds: totalRounds,
      letter: state.letter,
      phase: phase,
      answers: answers,
      donePlayerIds: List.unmodifiable(done),
      ownAnswers: phase == NpatPhase.answering ? state.answers[playerId] : null,
      roundPoints: phase == NpatPhase.results
          ? state.roundPoints
          : const <String, int>{},
      votesToReject: threshold,
    );
  }

  @override
  Map<String, dynamic> encode(NpatState state) => state.toJson();

  @override
  NpatState decode(Map<String, dynamic> json) => NpatState.fromJson(json);

  @override
  String phaseOf(NpatState state) => state.phase.name;

  @override
  int roundNumberOf(NpatState state) => state.roundNumber;

  @override
  Duration? phaseDuration(NpatState state) {
    return switch (state.phase) {
      NpatPhase.answering => answeringDuration,
      NpatPhase.review => reviewDuration,
      NpatPhase.results => null,
    };
  }

  @override
  Map<String, int> roundPoints(NpatState state) {
    if (state.phase != NpatPhase.results) return const {};
    return state.roundPoints;
  }

  @override
  bool isGameOver(NpatState state) {
    return state.phase == NpatPhase.results && state.roundNumber >= totalRounds;
  }

  void _requireEnoughPlayers(int count) {
    if (count < minPlayers) {
      throw GameRuleException(
        'You need at least $minPlayers players to start.',
      );
    }
  }

  String _pickLetter(List<String> used, Random random) {
    final available = [
      for (final letter in NpatRules.letters.split(''))
        if (!used.contains(letter)) letter,
    ];
    if (available.isEmpty) {
      throw StateError('No letters left to draw.');
    }
    return available[random.nextInt(available.length)];
  }

  String _answerText(NpatState state, String authorId, NpatCategory category) {
    final answers = state.answers[authorId];
    if (answers == null) return '';
    return switch (category) {
      NpatCategory.nameEntry => answers.name,
      NpatCategory.place => answers.place,
      NpatCategory.animal => answers.animal,
      NpatCategory.thing => answers.thing,
    };
  }

  int _votesToReject(NpatState state) {
    final otherPlayers = max(0, state.playerIds.length - 1);
    return otherPlayers ~/ 2 + 1;
  }

  int _rejectVotes(NpatState state, String authorId, NpatCategory category) {
    var count = 0;
    for (final entry in state.votes.entries) {
      final voterId = entry.key;
      if (voterId == authorId || !state.playerIds.contains(voterId)) continue;
      if (entry.value[authorId]?[category] == true) count++;
    }
    return count;
  }

  bool _isRejected(NpatState state, String authorId, NpatCategory category) {
    if (state.votes.isEmpty) return false;
    return _rejectVotes(state, authorId, category) >= _votesToReject(state);
  }

  /// One player's answer result, after scoring.
  _ScoreTable _scoreTable(NpatState state) {
    final cells = <String, Map<NpatCategory, _AnswerCell>>{};
    for (final id in state.playerIds) {
      cells[id] = {};
    }
    final roundPoints = {for (final id in state.playerIds) id: 0};

    for (final category in NpatCategory.values) {
      // Work out the valid, surviving answers first: blanks, rejected answers
      // and answers that do not start with the letter are out of the group.
      final groups = <String, List<String>>{};
      final normalized = <String, String>{};
      for (final id in state.playerIds) {
        final text = _answerText(state, id, category);
        final key = _normalize(text);
        final valid =
            key.isNotEmpty &&
            !_isRejected(state, id, category) &&
            _startsWithLetter(text, state.letter);
        if (!valid) {
          final status = key.isEmpty
              ? NpatAnswerStatus.blank
              : NpatAnswerStatus.rejected;
          cells[id]![category] = _AnswerCell(status, 0);
          continue;
        }
        normalized[id] = key;
        groups.putIfAbsent(key, () => []).add(id);
      }

      for (final id in state.playerIds) {
        final key = normalized[id];
        if (key == null) continue;
        final shared = (groups[key]?.length ?? 1) > 1;
        final cell = shared
            ? _AnswerCell(NpatAnswerStatus.shared, state.duplicatePoints)
            : const _AnswerCell(
                NpatAnswerStatus.unique,
                NpatRules.uniquePoints,
              );
        cells[id]![category] = cell;
        roundPoints[id] = roundPoints[id]! + cell.points;
      }
    }

    return _ScoreTable(cells, roundPoints);
  }

  String _normalize(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  bool _startsWithLetter(String text, String letter) {
    if (text.isEmpty) return false;
    final first = String.fromCharCode(text.runes.first).toUpperCase();
    return first == letter.toUpperCase();
  }
}

class _ScoreTable {
  const _ScoreTable(this._cells, this.roundPoints);

  final Map<String, Map<NpatCategory, _AnswerCell>> _cells;
  final Map<String, int> roundPoints;

  _AnswerCell? cellFor(String authorId, NpatCategory category) {
    return _cells[authorId]?[category];
  }
}

class _AnswerCell {
  const _AnswerCell(this.status, this.points);

  final NpatAnswerStatus status;
  final int points;
}
