import 'dart:convert';
import 'dart:math';

import 'package:gwarere_server/src/games/game_engine.dart';
import 'package:gwarere_server/src/games/game_registry.dart';
import 'package:gwarere_server/src/games/npat/npat_engine.dart';
import 'package:gwarere_server/src/games/og/og_engine.dart';
import 'package:gwarere_server/src/games/og/og_rules.dart';
import 'package:gwarere_server/src/games/og/og_state.dart';
import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:test/test.dart';

const _players = ['ada', 'tobi', 'kemi'];

GameContext _context({
  List<String> players = _players,
  int duplicatePoints = 5,
  int seed = 7,
}) {
  return GameContext(
    playerIds: players,
    duplicatePoints: duplicatePoints,
    random: Random(seed),
  );
}

SubmitAnswers _submit(
  String letter, {
  String name = '',
  String place = '',
  String animal = '',
  String thing = '',
}) {
  String word(String suffix) => suffix.isEmpty ? '' : '$letter$suffix';
  return SubmitAnswers(
    name: word(name),
    place: word(place),
    animal: word(animal),
    thing: word(thing),
  );
}

OgAnswerView _answer(OgView view, String authorId, NpatCategory category) {
  return view.answers.firstWhere(
    (answer) => answer.authorId == authorId && answer.category == category,
  );
}

String _text(OgState state, String author, NpatCategory category) {
  final answers = state.answers[author];
  if (answers == null) return '';
  return switch (category) {
    NpatCategory.nameEntry => answers.name,
    NpatCategory.place => answers.place,
    NpatCategory.animal => answers.animal,
    NpatCategory.thing => answers.thing,
  };
}

Matcher _ruleError(String message) {
  return isA<GameRuleException>().having((e) => e.message, 'message', message);
}

/// Starts a round, has the master pick [letter] and lets every player
/// submit [answers]; the master submits last so their move is the clock
/// that locks the round into grading.
OgState _openGrading(
  OgEngine engine,
  OgState state,
  Map<String, SubmitAnswers> answers, {
  String letter = 'A',
}) {
  var next = engine.apply(state, state.masterId, PickLetter(letter: letter));
  final master = next.masterId;
  for (final entry in answers.entries) {
    if (entry.key == master) continue;
    next = engine.apply(next, entry.key, entry.value);
  }
  return engine.apply(next, master, answers[master]!);
}

/// Grades every answer on the board as kept, then finishes grading.
OgState _keepAllAndFinish(OgEngine engine, OgState state) {
  var next = state;
  for (final author in state.playerIds) {
    for (final category in NpatCategory.values) {
      if (_text(next, author, category).isEmpty) continue;
      next = engine.apply(
        next,
        next.masterId,
        GradeAnswer(authorId: author, category: category, reject: false),
      );
    }
  }
  return engine.apply(next, next.masterId, FinishGrading());
}

void main() {
  group('OgEngine setup', () {
    test('starts round one in picking with the first player as master', () {
      final engine = OgEngine();
      final state = engine.start(_context());

      expect(state.roundNumber, 1);
      expect(state.phase, OgPhase.picking);
      expect(state.letter, isNull);
      expect(state.usedLetters, isEmpty);
      expect(state.masterId, 'ada');
      expect(state.answers, isEmpty);
      expect(engine.phaseOf(state), 'picking');
      expect(engine.roundNumberOf(state), 1);
      expect(engine.phaseDuration(state), OgRules.graceTime);
      expect(engine.roundPoints(state), isEmpty);
      expect(engine.isGameOver(state), isFalse);
      // The master is the clock: their moves restart the grace instead of
      // racing a fixed countdown.
      expect(engine.restartsDeadlineOnAction, isTrue);

      final view = engine.viewFor(state, 'ada');
      expect(view.roundNumber, 1);
      expect(view.totalRounds, OgRules.roundsPerGame);
      expect(view.letter, isNull);
      expect(view.phase, OgPhase.picking);
      expect(view.masterId, 'ada');
      expect(view.usedLetters, isEmpty);
      expect(view.answers, isEmpty);
      expect(view.ownAnswers, isNull);
      expect(view.donePlayerIds, isEmpty);
      expect(view.roundPoints, isEmpty);
    });

    test('refuses a single player', () {
      final engine = OgEngine();
      expect(
        () => engine.start(_context(players: ['ada'])),
        throwsA(_ruleError('You need at least 2 players to start.')),
      );
    });

    test('is registered under its game id', () {
      final registry = GameRegistry.defaults();
      expect(registry.byId('og'), isA<OgEngine>());
      expect(registry.byId('npat'), isA<NpatEngine>());
      expect(registry.byId('other'), isNull);
    });
  });

  group('OgEngine picking the letter', () {
    test('the master picks an unused letter and answering opens', () {
      final engine = OgEngine();
      final state = engine.start(_context());

      final answering = engine.apply(state, 'ada', PickLetter(letter: 'q'));
      expect(answering.phase, OgPhase.answering);
      expect(answering.letter, 'Q');
      expect(answering.usedLetters, ['Q']);
      expect(engine.phaseDuration(answering), isNull);

      final view = engine.viewFor(answering, 'tobi');
      expect(view.letter, 'Q');
      expect(view.phase, OgPhase.answering);
      expect(view.answers, isEmpty);
      expect(view.masterId, 'ada');
    });

    test('only the master may pick', () {
      final engine = OgEngine();
      final state = engine.start(_context());

      expect(
        () => engine.apply(state, 'tobi', PickLetter(letter: 'A')),
        throwsA(_ruleError('Only the master picks the letter.')),
      );
      expect(
        () => engine.apply(state, 'ada', PickLetter(letter: 'A')),
        returnsNormally,
      );
    });

    test('rejects letters outside A to Z and letters already used', () {
      final engine = OgEngine();
      final context = _context();
      final picking = engine.start(context);

      for (final bad in ['', 'AB', '1', '#']) {
        expect(
          () => engine.apply(picking, 'ada', PickLetter(letter: bad)),
          throwsA(_ruleError('Pick a letter from A to Z.')),
        );
      }

      final answering = engine.apply(picking, 'ada', PickLetter(letter: 'A'));
      expect(
        () => engine.apply(answering, 'ada', PickLetter(letter: 'B')),
        throwsA(_ruleError('The letter is already picked.')),
      );

      // In the next round the pool is one letter short.
      final results = _keepAllAndFinish(
        engine,
        _openGrading(engine, picking, {
          'ada': _submit('A', name: 'ada'),
          'tobi': _submit('A', name: 'tobi'),
          'kemi': _submit('A', name: 'kemi'),
        }),
      );
      final next = engine.nextRound(results, context);
      expect(
        () => engine.apply(next, next.masterId, PickLetter(letter: 'a')),
        throwsA(_ruleError('A has already been used this game.')),
      );
      expect(
        () => engine.apply(next, next.masterId, PickLetter(letter: 'B')),
        returnsNormally,
      );
    });

    test('nobody may submit before the letter is picked', () {
      final engine = OgEngine();
      final state = engine.start(_context());
      expect(
        () => engine.apply(state, 'ada', _submit('A', name: 'ada')),
        throwsA(_ruleError('The letter is not picked yet.')),
      );
    });
  });

  group('OgEngine submitting answers', () {
    test('the master submit locks every draft into grading', () {
      final engine = OgEngine();
      final state = engine.start(_context());

      var answering = engine.apply(state, 'ada', PickLetter(letter: 'A'));
      answering = engine.apply(
        answering,
        'tobi',
        _submit('A', name: 'tobi', place: 'abuja'),
      );
      expect(answering.phase, OgPhase.answering);
      expect(answering.submitOrder, ['tobi']);

      // The master's own submit is the clock: it closes answering for
      // everyone and opens the grading board, holding every draft so far.
      final grading = engine.apply(
        answering,
        'ada',
        _submit('A', name: 'ada', animal: 'ant'),
      );
      expect(grading.phase, OgPhase.grading);
      expect(grading.answers.keys, ['tobi', 'ada']);
      expect(grading.submitOrder, ['tobi', 'ada']);

      // A locked draft cannot be replaced...
      expect(
        () => engine.apply(
          grading,
          'tobi',
          _submit('A', name: 'changed'),
        ),
        throwsA(_ruleError('Answers are closed for this round.')),
      );
      // ...but a draft that was never sent still locks in as it arrives,
      // because the master's clock locks whatever the phones hold.
      final arrived = engine.apply(grading, 'kemi', _submit('A', name: 'kemi'));
      expect(arrived.phase, OgPhase.grading);
      expect(arrived.answers.keys, ['tobi', 'ada', 'kemi']);
      expect(
        () => engine.apply(arrived, 'kemi', _submit('A', name: 'again')),
        throwsA(_ruleError('Answers are closed for this round.')),
      );
    });

    test('players may replace their answers while answering is open', () {
      final engine = OgEngine();
      var state = engine.apply(
        engine.start(_context()),
        'ada',
        PickLetter(letter: 'A'),
      );
      state = engine.apply(state, 'tobi', _submit('A', name: 'first'));
      state = engine.apply(state, 'tobi', _submit('A', name: 'second'));
      expect(state.answers['tobi']?.name, 'Asecond');
      expect(state.submitOrder, ['tobi']);
      expect(state.phase, OgPhase.answering);
    });

    test('cleans, blanks and checks answers against the letter', () {
      final engine = OgEngine();
      final state = engine.apply(
        engine.start(_context()),
        'ada',
        PickLetter(letter: 'A'),
      );

      final cleaned = engine.apply(
        state,
        'ada',
        SubmitAnswers(
          name: '  Aada   the  Great ',
          place: '   ',
          animal: 'ant',
          thing: 'Apple',
        ),
      );
      final saved = cleaned.answers['ada']!;
      expect(saved.name, 'Aada the Great');
      expect(saved.place, '');
      expect(saved.animal, 'ant');
      expect(saved.thing, 'Apple');

      expect(
        () => engine.apply(
          state,
          'ada',
          SubmitAnswers(name: 'Wrong', place: '', animal: '', thing: ''),
        ),
        throwsA(_ruleError('Answers must start with A.')),
      );
      expect(
        () => engine.apply(
          state,
          'ada',
          SubmitAnswers(
            name: 'A${'a' * OgRules.maxAnswerLength}',
            place: '',
            animal: '',
            thing: '',
          ),
        ),
        throwsA(
          _ruleError(
            'Keep each answer to ${OgRules.maxAnswerLength} characters or fewer.',
          ),
        ),
      );
    });

    test('rejects moves from someone not in the round', () {
      final engine = OgEngine();
      final state = engine.start(_context());
      expect(
        () => engine.apply(
          state,
          'outsider',
          PickLetter(letter: 'A'),
        ),
        throwsA(_ruleError('You are not in this round.')),
      );
    });
  });

  group('OgEngine grading', () {
    test('the board is live for everyone while the master decides', () {
      final engine = OgEngine();
      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'ada'),
        'tobi': _submit('A', name: 'tobi'),
        'kemi': _submit('A', name: 'kemi'),
      });
      expect(grading.phase, OgPhase.grading);

      // Every player sees every answer at once, so the room can argue as
      // the master works.
      final otherView = engine.viewFor(grading, 'tobi');
      expect(otherView.answers, hasLength(12));
      expect(otherView.ownAnswers, isNotNull);
      final adaName = _answer(otherView, 'ada', NpatCategory.nameEntry);
      expect(adaName.text, 'Aada');
      expect(adaName.grade, OgGrade.ungraded);
      expect(adaName.status, NpatAnswerStatus.pending);
      expect(adaName.points, isNull);
      expect(
        _answer(otherView, 'tobi', NpatCategory.place).status,
        NpatAnswerStatus.blank,
      );
      expect(otherView.donePlayerIds, ['tobi', 'kemi', 'ada']);

      // The master's decision lands on everyone's screen immediately.
      final graded = engine.apply(
        grading,
        'ada',
        GradeAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: false,
        ),
      );
      final view = engine.viewFor(graded, 'kemi');
      expect(
        _answer(view, 'ada', NpatCategory.nameEntry).grade,
        OgGrade.kept,
      );
      expect(
        _answer(view, 'tobi', NpatCategory.nameEntry).grade,
        OgGrade.ungraded,
      );
    });

    test('only the master grades, and they may grade their own card', () {
      final engine = OgEngine();
      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'ada'),
        'tobi': _submit('A', name: 'tobi'),
        'kemi': _submit('A', name: 'kemi'),
      });

      expect(
        () => engine.apply(
          grading,
          'tobi',
          GradeAnswer(
            authorId: 'ada',
            category: NpatCategory.nameEntry,
            reject: true,
          ),
        ),
        throwsA(_ruleError('Only the master grades.')),
      );
      expect(
        () => engine.apply(grading, 'ada', FinishGrading()),
        throwsA(
          isA<GameRuleException>().having(
            (e) => e.message,
            'message',
            contains('still ungraded'),
          ),
        ),
      );

      // The master grades their own answer like anyone else's.
      final own = engine.apply(
        grading,
        'ada',
        GradeAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      expect(
        _answer(
          engine.viewFor(own, 'ada'),
          'ada',
          NpatCategory.nameEntry,
        ).grade,
        OgGrade.rejected,
      );
    });

    test('rules out grading outside the phase and blank answers', () {
      final engine = OgEngine();
      final picking = engine.start(_context());
      expect(
        () => engine.apply(
          picking,
          'ada',
          GradeAnswer(
            authorId: 'ada',
            category: NpatCategory.nameEntry,
            reject: false,
          ),
        ),
        throwsA(_ruleError('There is no grading going on.')),
      );

      final answering = engine.apply(picking, 'ada', PickLetter(letter: 'A'));
      expect(
        () => engine.apply(
          answering,
          'ada',
          GradeAnswer(
            authorId: 'ada',
            category: NpatCategory.nameEntry,
            reject: false,
          ),
        ),
        throwsA(_ruleError('There is no grading going on.')),
      );

      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'ada'),
        'tobi': _submit('A', name: 'tobi'),
        'kemi': _submit('A', name: 'kemi'),
      });
      expect(
        () => engine.apply(
          grading,
          'ada',
          GradeAnswer(
            authorId: 'ghost',
            category: NpatCategory.nameEntry,
            reject: false,
          ),
        ),
        throwsA(_ruleError('That answer is not on the board.')),
      );
      expect(
        () => engine.apply(
          grading,
          'ada',
          GradeAnswer(
            authorId: 'ada',
            category: NpatCategory.place,
            reject: false,
          ),
        ),
        throwsA(_ruleError('That answer is not on the board.')),
      );

      final results = _keepAllAndFinish(engine, grading);
      expect(
        () => engine.apply(
          results,
          'ada',
          GradeAnswer(
            authorId: 'ada',
            category: NpatCategory.nameEntry,
            reject: false,
          ),
        ),
        throwsA(_ruleError('There is no grading going on.')),
      );
      expect(
        () => engine.apply(results, 'ada', FinishGrading()),
        throwsA(_ruleError('There is no grading to finish.')),
      );
      expect(
        () => engine.apply(results, 'tobi', FinishGrading()),
        throwsA(_ruleError('There is no grading to finish.')),
      );
    });

    test('answers cannot be submitted once grading has finished', () {
      final engine = OgEngine();
      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'ada'),
        'tobi': _submit('A', name: 'tobi'),
        'kemi': _submit('A', name: 'kemi'),
      });
      final results = _keepAllAndFinish(engine, grading);
      expect(
        () => engine.apply(results, 'kemi', _submit('A', name: 'kemi')),
        throwsA(_ruleError('Answers are closed for this round.')),
      );
    });
  });

  group('OgEngine scoring', () {
    for (final duplicatePoints in [5, 0, -5]) {
      test('scores unique 10, shared $duplicatePoints and blank 0', () {
        final engine = OgEngine();
        final state = engine.start(_context(duplicatePoints: duplicatePoints));

        final grading = _openGrading(engine, state, {
          'ada': _submit(
            'A',
            name: 'ada',
            place: 'abuja',
            animal: 'ant',
            thing: 'apple',
          ),
          'tobi': _submit(
            'A',
            name: 'ada',
            place: 'accra',
            animal: '',
            thing: 'apple',
          ),
          'kemi': _submit(
            'A',
            name: 'kemi',
            place: 'abidjan',
            animal: 'ape',
            thing: 'apple',
          ),
        });
        expect(grading.phase, OgPhase.grading);
        expect(engine.roundPoints(grading), isEmpty);

        final results = _keepAllAndFinish(engine, grading);
        expect(results.phase, OgPhase.results);

        final shared = duplicatePoints;
        expect(engine.roundPoints(results), {
          'ada': shared + 10 + 10 + shared,
          'tobi': shared + 10 + 0 + shared,
          'kemi': 10 + 10 + 10 + shared,
        });

        final view = engine.viewFor(results, 'tobi');
        expect(view.roundPoints, engine.roundPoints(results));
        expect(view.answers, hasLength(12));
        final adaName = _answer(view, 'ada', NpatCategory.nameEntry);
        expect(adaName.status, NpatAnswerStatus.shared);
        expect(adaName.grade, OgGrade.kept);
        expect(adaName.points, shared);
        final tobiAnimal = _answer(view, 'tobi', NpatCategory.animal);
        expect(tobiAnimal.status, NpatAnswerStatus.blank);
        expect(tobiAnimal.text, '');
        expect(tobiAnimal.points, 0);
        final kemiAnimal = _answer(view, 'kemi', NpatCategory.animal);
        expect(kemiAnimal.status, NpatAnswerStatus.unique);
        expect(kemiAnimal.points, 10);
      });
    }

    test('a rejected answer scores zero and leaves its twin unique', () {
      final engine = OgEngine();
      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'same'),
        'tobi': _submit('A', name: 'same'),
        'kemi': _submit('A', name: 'kemi'),
      });

      var next = engine.apply(
        grading,
        'ada',
        GradeAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      next = engine.apply(
        next,
        'ada',
        GradeAnswer(
          authorId: 'tobi',
          category: NpatCategory.nameEntry,
          reject: false,
        ),
      );
      next = engine.apply(
        next,
        'ada',
        GradeAnswer(
          authorId: 'kemi',
          category: NpatCategory.nameEntry,
          reject: false,
        ),
      );
      final results = engine.apply(next, 'ada', FinishGrading());

      expect(engine.roundPoints(results), {'ada': 0, 'tobi': 10, 'kemi': 10});
      final view = engine.viewFor(results, 'kemi');
      final rejected = _answer(view, 'ada', NpatCategory.nameEntry);
      expect(rejected.grade, OgGrade.rejected);
      expect(rejected.status, NpatAnswerStatus.rejected);
      expect(rejected.points, 0);
      expect(
        _answer(view, 'tobi', NpatCategory.nameEntry).status,
        NpatAnswerStatus.unique,
      );
      expect(
        _answer(view, 'tobi', NpatCategory.nameEntry).points,
        10,
      );
    });

    test('ignores case and extra spaces when spotting duplicates', () {
      final engine = OgEngine();
      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'ada'),
        'tobi': SubmitAnswers(
          name: '  aada  ',
          place: '',
          animal: '',
          thing: '',
        ),
        'kemi': _submit('A', name: 'kemi'),
      });
      final results = _keepAllAndFinish(engine, grading);
      final view = engine.viewFor(results, 'ada');
      expect(
        _answer(view, 'ada', NpatCategory.nameEntry).status,
        NpatAnswerStatus.shared,
      );
      expect(
        _answer(view, 'tobi', NpatCategory.nameEntry).status,
        NpatAnswerStatus.shared,
      );
      expect(
        _answer(view, 'kemi', NpatCategory.nameEntry).status,
        NpatAnswerStatus.unique,
      );
    });
  });

  group('OgEngine timeouts', () {
    test('picking grace takes a letter so the round still moves', () {
      final engine = OgEngine();
      final state = engine.start(_context());

      final answering = engine.onTimeout(state);
      expect(answering.phase, OgPhase.answering);
      expect(answering.letter, isNotNull);
      expect(OgRules.letters, contains(answering.letter));
      expect(answering.usedLetters, [answering.letter]);
      expect(engine.phaseDuration(answering), isNull);
    });

    test('grading grace keeps decisions and keeps the rest', () {
      final engine = OgEngine();
      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'ada', place: 'abuja'),
        'tobi': _submit('A', name: 'ada'),
        'kemi': _submit('A', name: 'kemi'),
      });
      final partlyGraded = engine.apply(
        grading,
        'ada',
        GradeAnswer(
          authorId: 'tobi',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );

      final results = engine.onTimeout(partlyGraded);
      expect(results.phase, OgPhase.results);
      expect(engine.phaseDuration(results), isNull);
      // The decision the master made stands; everything they never got to
      // is kept so the round still scores.
      expect(
        results.grades['tobi']?[NpatCategory.nameEntry],
        OgGrade.rejected,
      );
      expect(
        results.grades['ada']?[NpatCategory.nameEntry],
        OgGrade.kept,
      );
      expect(engine.roundPoints(results), {'ada': 20, 'tobi': 0, 'kemi': 10});
      expect(
        engine.roundPoints(engine.onTimeout(results)),
        engine.roundPoints(results),
      );
    });

    test('an answering timeout would lock the round into grading', () {
      // No timer runs while the master is the clock, so this cannot fire;
      // should the service ever schedule one, it must not lose drafts.
      final engine = OgEngine();
      var state = engine.apply(
        engine.start(_context()),
        'ada',
        PickLetter(letter: 'A'),
      );
      state = engine.apply(state, 'tobi', _submit('A', name: 'tobi'));

      final grading = engine.onTimeout(state);
      expect(grading.phase, OgPhase.grading);
      expect(grading.answers.keys, ['tobi']);
    });
  });

  group('OgEngine rounds and the master role', () {
    test('next round hands the master role along the table', () {
      final engine = OgEngine();
      final context = _context();
      var state = engine.start(context);
      expect(state.masterId, 'ada');

      for (final expectedMaster in ['tobi', 'kemi', 'ada', 'tobi']) {
        final letter = OgRules.letters[state.roundNumber - 1];
        final results = _keepAllAndFinish(
          engine,
          _openGrading(
            engine,
            state,
            {
              'ada': _submit(letter, name: 'ada'),
              'tobi': _submit(letter, name: 'tobi'),
              'kemi': _submit(letter, name: 'kemi'),
            },
            letter: letter,
          ),
        );
        state = engine.nextRound(results, context);
        expect(state.masterId, expectedMaster);
        expect(state.phase, OgPhase.picking);
        expect(state.letter, isNull);
        expect(state.answers, isEmpty);
        expect(state.grades, isEmpty);
        expect(state.roundPoints, isEmpty);
      }
      expect(state.roundNumber, 5);
    });

    test('refuses to advance before results or after the last round', () {
      final engine = OgEngine(totalRounds: 2);
      final context = _context();
      final state = engine.start(context);
      expect(
        () => engine.nextRound(state, context),
        throwsA(_ruleError('Finish the current round first.')),
      );

      final results = _keepAllAndFinish(
        engine,
        _openGrading(engine, state, {
          'ada': _submit('A', name: 'ada'),
          'tobi': _submit('A', name: 'tobi'),
          'kemi': _submit('A', name: 'kemi'),
        }),
      );
      final next = engine.nextRound(results, context);
      final lastResults = _keepAllAndFinish(
        engine,
        _openGrading(
          engine,
          next,
          {
            'ada': _submit('B', name: 'ada'),
            'tobi': _submit('B', name: 'tobi'),
            'kemi': _submit('B', name: 'kemi'),
          },
          letter: 'B',
        ),
      );
      expect(engine.isGameOver(lastResults), isTrue);
      expect(
        () => engine.nextRound(lastResults, context),
        throwsA(_ruleError('The game is over.')),
      );
    });

    test('a full game walks the alphabet and spends it after 26 rounds', () {
      final engine = OgEngine();
      final context = _context(seed: 3);
      var state = engine.start(context);
      final letters = <String>{};
      final masters = <String>[];

      for (var round = 1; round <= OgRules.roundsPerGame; round++) {
        masters.add(state.masterId);
        final letter = OgRules.letters[round - 1];
        final results = _keepAllAndFinish(
          engine,
          _openGrading(
            engine,
            state,
            {
              'ada': _submit(letter, name: 'ada'),
              'tobi': _submit(letter, name: 'tobi'),
              'kemi': _submit(letter, name: 'kemi'),
            },
            letter: letter,
          ),
        );
        expect(results.letter, letter);
        letters.add(letter);
        expect(
          engine.isGameOver(results),
          round == OgRules.roundsPerGame,
        );
        if (round == OgRules.roundsPerGame) break;
        state = engine.nextRound(results, context);
        expect(state.usedLetters, letters.toList());
      }
      expect(letters, hasLength(OgRules.roundsPerGame));
      expect(masters, hasLength(OgRules.roundsPerGame));
      expect(masters.take(6), [
        'ada',
        'tobi',
        'kemi',
        'ada',
        'tobi',
        'kemi',
      ]);
    });
  });

  group('OgEngine players leaving', () {
    test('a leaving master passes the role to the next player', () {
      final engine = OgEngine();
      final state = engine.start(_context());

      final withoutAda = engine.onPlayerLeft(state, 'ada');
      expect(withoutAda.playerIds, ['tobi', 'kemi']);
      expect(withoutAda.masterId, 'tobi');

      // The last player in line wraps back to the front of the table.
      final kemiMaster = state.copyWith(masterId: 'kemi');
      final withoutKemi = engine.onPlayerLeft(kemiMaster, 'kemi');
      expect(withoutKemi.masterId, 'ada');
    });

    test('a leaving player takes their answers and grades with them', () {
      final engine = OgEngine();
      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'ada'),
        'tobi': _submit('A', name: 'tobi'),
        'kemi': _submit('A', name: 'kemi'),
      });

      final withoutTobi = engine.onPlayerLeft(grading, 'tobi');
      expect(withoutTobi.playerIds, ['ada', 'kemi']);
      expect(withoutTobi.masterId, 'ada');
      expect(withoutTobi.answers.containsKey('tobi'), isFalse);
      expect(withoutTobi.submitOrder, ['kemi', 'ada']);
      expect(withoutTobi.grades.containsKey('tobi'), isFalse);

      // The remaining board still grades and scores without them.
      final results = _keepAllAndFinish(engine, withoutTobi);
      expect(
        engine.roundPoints(results).keys,
        unorderedEquals(['ada', 'kemi']),
      );
    });

    test('leaves the state alone for someone already gone', () {
      final engine = OgEngine();
      final state = engine.start(_context());
      expect(engine.onPlayerLeft(state, 'ghost'), same(state));
    });
  });

  group('OgEngine encoding', () {
    test('round-trips state through JSON with grades and points', () {
      final engine = OgEngine();
      final grading = _openGrading(engine, engine.start(_context()), {
        'ada': _submit('A', name: 'ada'),
        'tobi': _submit('A', name: 'tobi', place: 'accra'),
        'kemi': _submit('A', name: 'kemi'),
      });
      var next = engine.apply(
        grading,
        'ada',
        GradeAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      next = engine.apply(
        next,
        'ada',
        GradeAnswer(
          authorId: 'tobi',
          category: NpatCategory.nameEntry,
          reject: false,
        ),
      );

      final encoded = jsonEncode(engine.encode(next));
      final decoded = engine.decode(
        jsonDecode(encoded) as Map<String, dynamic>,
      );
      expect(encoded, jsonEncode(engine.encode(decoded)));
      expect(decoded.phase, OgPhase.grading);
      expect(decoded.letter, 'A');
      expect(decoded.masterId, 'ada');
      expect(decoded.grades['ada']?[NpatCategory.nameEntry], OgGrade.rejected);
      expect(decoded.grades['tobi']?[NpatCategory.nameEntry], OgGrade.kept);

      final results = _keepAllAndFinish(engine, decoded);
      final reDecoded = engine.decode(
        jsonDecode(jsonEncode(engine.encode(results))) as Map<String, dynamic>,
      );
      expect(engine.roundPoints(reDecoded), engine.roundPoints(results));
      expect(
        engine.viewFor(reDecoded, 'kemi').answers,
        hasLength(12),
      );
    });
  });
}
