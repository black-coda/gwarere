import 'dart:math';

import '../../generated/protocol.dart';
import '../game_engine.dart';
import 'og_rules.dart';
import 'og_state.dart';

/// I call on (O.G): the variant of Auto Mode where every round has its own
/// master. For that round the master picks the letter from the ones the
/// game has not used, everyone writes, and the master's own submit is the
/// clock — it locks in every draft still on the table. Then the master
/// grades every card in the open, their own included, and the room watches
/// the decisions land so they can argue. The role then passes to the next
/// player: round 1 is mastered by the first player in join order, round 2
/// by the second, one letter per round, until the alphabet is spent.
///
/// Scoring per answer: blank or rejected 0, unique 10, shared
/// `duplicatePoints` (5, 0 or -5). An ungraded answer is kept — but the
/// master may not finish grading while any answer is still ungraded; only
/// the disconnect grace fills that in.
class OgEngine implements GameEngine<OgState> {
  OgEngine({
    this.graceDuration = OgRules.graceTime,
    this.totalRounds = OgRules.roundsPerGame,
    Random? random,
  }) : _random = random ?? Random();

  /// How long the room waits for an absent master, during letter picking
  /// or grading, before deciding for them.
  final Duration graceDuration;

  final int totalRounds;

  /// The only source of randomness engines use; the grace path picks the
  /// letter a disconnected master never picked.
  final Random _random;

  @override
  String get id => OgRules.gameId;

  @override
  int get minPlayers => OgRules.minPlayers;

  @override
  bool get restartsDeadlineOnAction => true;

  @override
  OgState start(GameContext context) {
    _requireEnoughPlayers(context.playerIds.length);
    return OgState(
      roundNumber: 1,
      letter: null,
      usedLetters: const [],
      phase: OgPhase.picking,
      masterId: context.playerIds.first,
      playerIds: List.unmodifiable(context.playerIds),
      duplicatePoints: context.duplicatePoints,
      answers: const {},
      submitOrder: const [],
      grades: const {},
      roundPoints: const {},
    );
  }

  @override
  OgState nextRound(OgState state, GameContext context) {
    if (state.phase != OgPhase.results) {
      throw const GameRuleException('Finish the current round first.');
    }
    if (state.roundNumber >= totalRounds) {
      throw const GameRuleException('The game is over.');
    }
    _requireEnoughPlayers(context.playerIds.length);
    final playerIds = List<String>.unmodifiable(context.playerIds);
    // Round N is mastered by the player at index N - 1 in join order, so
    // the role walks the table and comes back around as the alphabet runs.
    return OgState(
      roundNumber: state.roundNumber + 1,
      letter: null,
      usedLetters: List.unmodifiable(state.usedLetters),
      phase: OgPhase.picking,
      masterId: playerIds[state.roundNumber % playerIds.length],
      playerIds: playerIds,
      duplicatePoints: context.duplicatePoints,
      answers: const {},
      submitOrder: const [],
      grades: const {},
      roundPoints: const {},
    );
  }

  @override
  OgState apply(OgState state, String playerId, PlayerAction action) {
    if (!state.playerIds.contains(playerId)) {
      throw const GameRuleException('You are not in this round.');
    }
    return switch (action) {
      PickLetter() => _pickLetter(state, playerId, action),
      SubmitAnswers() => _submit(state, playerId, action),
      GradeAnswer() => _grade(state, playerId, action),
      FinishGrading() => _finish(state, playerId),
      _ => throw const GameRuleException(
        'That move does not belong to this game.',
      ),
    };
  }

  OgState _pickLetter(OgState state, String playerId, PickLetter action) {
    if (state.phase != OgPhase.picking) {
      throw const GameRuleException('The letter is already picked.');
    }
    if (playerId != state.masterId) {
      throw const GameRuleException('Only the master picks the letter.');
    }
    final letter = action.letter.trim().toUpperCase();
    if (letter.length != 1 || !OgRules.letters.contains(letter)) {
      throw const GameRuleException('Pick a letter from A to Z.');
    }
    if (state.usedLetters.contains(letter)) {
      throw GameRuleException('$letter has already been used this game.');
    }
    return state.copyWith(
      letter: letter,
      usedLetters: List.unmodifiable([...state.usedLetters, letter]),
      phase: OgPhase.answering,
    );
  }

  OgState _submit(OgState state, String playerId, SubmitAnswers action) {
    if (state.letter == null) {
      throw const GameRuleException('The letter is not picked yet.');
    }
    final locked = state.answers.containsKey(playerId);
    // Open while answering: a player may replace their own answers until
    // the master locks the round by submitting. Once the master has
    // submitted, a draft that was never sent still locks in as it arrives,
    // but a player who already sent theirs cannot change it.
    final open = state.phase == OgPhase.answering;
    final lateArrival = state.phase == OgPhase.grading && !locked;
    if (!open && !lateArrival) {
      throw const GameRuleException('Answers are closed for this round.');
    }

    final answers = NpatAnswers(
      name: _cleanAnswer(action.name, state.letter!),
      place: _cleanAnswer(action.place, state.letter!),
      animal: _cleanAnswer(action.animal, state.letter!),
      thing: _cleanAnswer(action.thing, state.letter!),
    );

    final nextAnswers = {...state.answers, playerId: answers};
    final nextSubmitOrder = state.submitOrder.contains(playerId)
        ? state.submitOrder
        : [...state.submitOrder, playerId];

    // The master's submit is the clock: it ends answering for everyone
    // and moves the round into the open grading board.
    final masterLocked =
        state.phase == OgPhase.answering && playerId == state.masterId;
    return state.copyWith(
      answers: Map.unmodifiable(nextAnswers),
      submitOrder: List.unmodifiable(nextSubmitOrder),
      phase: masterLocked ? OgPhase.grading : state.phase,
    );
  }

  String _cleanAnswer(String raw, String letter) {
    final text = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return '';
    if (text.runes.length > OgRules.maxAnswerLength) {
      throw GameRuleException(
        'Keep each answer to ${OgRules.maxAnswerLength} characters or fewer.',
      );
    }
    final first = String.fromCharCode(text.runes.first).toUpperCase();
    if (first != letter.toUpperCase()) {
      throw GameRuleException('Answers must start with $letter.');
    }
    return text;
  }

  OgState _grade(OgState state, String playerId, GradeAnswer action) {
    if (state.phase != OgPhase.grading) {
      throw const GameRuleException('There is no grading going on.');
    }
    if (playerId != state.masterId) {
      throw const GameRuleException('Only the master grades.');
    }
    if (!state.playerIds.contains(action.authorId)) {
      throw const GameRuleException('That answer is not on the board.');
    }
    final answer = _answerText(state, action.authorId, action.category);
    if (answer.isEmpty) {
      throw const GameRuleException('That answer is not on the board.');
    }

    final nextGrades = <String, Map<NpatCategory, OgGrade>>{
      for (final author in state.grades.entries)
        author.key: Map.unmodifiable(author.value),
    };
    final byCategory = <NpatCategory, OgGrade>{...?nextGrades[action.authorId]};
    byCategory[action.category] = action.reject
        ? OgGrade.rejected
        : OgGrade.kept;
    nextGrades[action.authorId] = Map.unmodifiable(byCategory);

    return state.copyWith(grades: Map.unmodifiable(nextGrades));
  }

  OgState _finish(OgState state, String playerId) {
    if (state.phase != OgPhase.grading) {
      throw const GameRuleException('There is no grading to finish.');
    }
    if (playerId != state.masterId) {
      throw const GameRuleException('Only the master grades.');
    }
    for (final author in state.playerIds) {
      for (final category in NpatCategory.values) {
        if (_answerText(state, author, category).isEmpty) continue;
        if (state.grades[author]?[category] == null) {
          throw GameRuleException(
            'Grade every answer before finishing — '
            '${_answerText(state, author, category)} is still ungraded.',
          );
        }
      }
    }
    return _toResults(state);
  }

  @override
  OgState onTimeout(OgState state) {
    switch (state.phase) {
      case OgPhase.picking:
        // The master never came back for their letter: take one at random
        // from the letters still in the pool and get the round moving.
        final available = [
          for (final letter in OgRules.letters.split(''))
            if (!state.usedLetters.contains(letter)) letter,
        ];
        if (available.isEmpty) return state;
        final letter = available[_random.nextInt(available.length)];
        return state.copyWith(
          letter: letter,
          usedLetters: List.unmodifiable([...state.usedLetters, letter]),
          phase: OgPhase.answering,
        );
      case OgPhase.answering:
        // No timer runs while answering, so this cannot fire; should the
        // service ever change that, lock in what the server has and grade.
        return state.copyWith(phase: OgPhase.grading);
      case OgPhase.grading:
        // The master went quiet: their decisions so far stand and every
        // answer they never got to is kept, so the round still scores.
        return _toResults(_fillUngraded(state));
      case OgPhase.results:
        return state;
    }
  }

  @override
  OgState onPlayerLeft(OgState state, String playerId) {
    if (!state.playerIds.contains(playerId)) return state;
    final remaining = [
      for (final id in state.playerIds)
        if (id != playerId) id,
    ];
    if (remaining.isEmpty) return state;

    var masterId = state.masterId;
    if (masterId == playerId) {
      // The role passes to the player who was next in line, wrapping
      // around the table.
      final leftAt = state.playerIds.indexOf(playerId);
      masterId = remaining[leftAt % remaining.length];
    }
    return state.copyWith(
      playerIds: List.unmodifiable(remaining),
      masterId: masterId,
      answers: Map.unmodifiable({
        for (final entry in state.answers.entries)
          if (entry.key != playerId) entry.key: entry.value,
      }),
      submitOrder: List.unmodifiable([
        for (final id in state.submitOrder)
          if (id != playerId) id,
      ]),
      grades: Map.unmodifiable({
        for (final entry in state.grades.entries)
          if (entry.key != playerId) entry.key: entry.value,
      }),
    );
  }

  @override
  OgView viewFor(OgState state, String playerId) {
    final answers = <OgAnswerView>[];
    final phase = state.phase;

    if (phase == OgPhase.grading || phase == OgPhase.results) {
      final table = phase == OgPhase.results ? _scoreTable(state) : null;
      for (final author in state.playerIds) {
        for (final category in NpatCategory.values) {
          final text = _answerText(state, author, category);
          final grade = state.grades[author]?[category] ?? OgGrade.ungraded;
          final cell = table?.cellFor(author, category);
          answers.add(
            OgAnswerView(
              authorId: author,
              category: category,
              text: text,
              grade: grade,
              status:
                  cell?.status ??
                  (text.isEmpty
                      ? NpatAnswerStatus.blank
                      : grade == OgGrade.rejected
                      ? NpatAnswerStatus.rejected
                      : NpatAnswerStatus.pending),
              points: cell?.points,
            ),
          );
        }
      }
    }

    final done = switch (phase) {
      OgPhase.picking => const <String>[],
      OgPhase.answering || OgPhase.grading => state.submitOrder,
      OgPhase.results => const <String>[],
    };

    final showOwn =
        phase == OgPhase.answering ||
        (phase == OgPhase.grading && state.answers.containsKey(playerId));

    return OgView(
      roundNumber: state.roundNumber,
      totalRounds: totalRounds,
      letter: state.letter,
      phase: phase,
      masterId: state.masterId,
      usedLetters: List.unmodifiable(state.usedLetters),
      answers: List.unmodifiable(answers),
      donePlayerIds: List.unmodifiable(done),
      ownAnswers: showOwn ? state.answers[playerId] : null,
      roundPoints: phase == OgPhase.results
          ? state.roundPoints
          : const <String, int>{},
    );
  }

  @override
  Map<String, dynamic> encode(OgState state) => state.toJson();

  @override
  OgState decode(Map<String, dynamic> json) => OgState.fromJson(json);

  @override
  String phaseOf(OgState state) => state.phase.name;

  @override
  int roundNumberOf(OgState state) => state.roundNumber;

  @override
  Duration? phaseDuration(OgState state) {
    return switch (state.phase) {
      // The grace only exists to free a room from a master who never
      // comes back; an active master is never raced by it because every
      // move restarts the deadline.
      OgPhase.picking => graceDuration,
      OgPhase.answering => null,
      OgPhase.grading => graceDuration,
      OgPhase.results => null,
    };
  }

  @override
  Map<String, int> roundPoints(OgState state) {
    if (state.phase != OgPhase.results) return const {};
    return state.roundPoints;
  }

  @override
  bool isGameOver(OgState state) {
    return state.phase == OgPhase.results && state.roundNumber >= totalRounds;
  }

  void _requireEnoughPlayers(int count) {
    if (count < minPlayers) {
      throw GameRuleException(
        'You need at least $minPlayers players to start.',
      );
    }
  }

  String _answerText(OgState state, String authorId, NpatCategory category) {
    final answers = state.answers[authorId];
    if (answers == null) return '';
    return switch (category) {
      NpatCategory.nameEntry => answers.name,
      NpatCategory.place => answers.place,
      NpatCategory.animal => answers.animal,
      NpatCategory.thing => answers.thing,
    };
  }

  OgState _fillUngraded(OgState state) {
    final grades = <String, Map<NpatCategory, OgGrade>>{
      for (final author in state.playerIds)
        author: {
          for (final category in NpatCategory.values)
            if (_answerText(state, author, category).isNotEmpty)
              category: state.grades[author]?[category] ?? OgGrade.kept,
        },
    };
    return state.copyWith(grades: Map.unmodifiable(grades));
  }

  OgState _toResults(OgState state) {
    if (state.phase == OgPhase.results) return state;
    final scored = state.copyWith(phase: OgPhase.results);
    final table = _scoreTable(scored);
    return scored.copyWith(roundPoints: Map.unmodifiable(table.roundPoints));
  }

  /// One player's answer result, after scoring: the master's rejections
  /// are out, the rest group into unique and shared answers.
  _ScoreTable _scoreTable(OgState state) {
    final cells = <String, Map<NpatCategory, _AnswerCell>>{};
    for (final id in state.playerIds) {
      cells[id] = {};
    }
    final roundPoints = {for (final id in state.playerIds) id: 0};

    for (final category in NpatCategory.values) {
      // Work out the valid, surviving answers first: blanks and answers
      // the master rejected are out of the group.
      final groups = <String, List<String>>{};
      final normalized = <String, String>{};
      for (final id in state.playerIds) {
        final text = _answerText(state, id, category);
        final key = _normalize(text);
        final rejected = state.grades[id]?[category] == OgGrade.rejected;
        final valid =
            key.isNotEmpty &&
            !rejected &&
            _startsWithLetter(text, state.letter ?? '');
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
                OgRules.uniquePoints,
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
    if (text.isEmpty || letter.isEmpty) return false;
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
