import 'dart:convert';
import 'dart:math';

import 'package:gwarere_server/src/games/game_engine.dart';
import 'package:gwarere_server/src/games/game_registry.dart';
import 'package:gwarere_server/src/games/npat/npat_engine.dart';
import 'package:gwarere_server/src/games/npat/npat_rules.dart';
import 'package:gwarere_server/src/games/npat/npat_state.dart';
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

NpatState _submitAll(
  NpatEngine engine,
  NpatState state,
  List<String> players,
  Map<String, SubmitAnswers> answers,
) {
  var next = state;
  for (final player in players) {
    next = engine.apply(next, player, answers[player]!);
  }
  return next;
}

NpatState _finishReviewAll(
  NpatEngine engine,
  NpatState state,
  List<String> players,
) {
  var next = state;
  for (final player in players) {
    next = engine.apply(next, player, FinishReview());
  }
  return next;
}

NpatAnswerView _answer(
  NpatView view,
  String authorId,
  NpatCategory category,
) {
  return view.answers.firstWhere(
    (answer) => answer.authorId == authorId && answer.category == category,
  );
}

Matcher _ruleError(String message) {
  return isA<GameRuleException>().having((e) => e.message, 'message', message);
}

void main() {
  group('NpatEngine setup', () {
    test('starts round one in answering with a letter and no answers', () {
      final engine = NpatEngine();
      final state = engine.start(_context());

      expect(state.roundNumber, 1);
      expect(state.phase, NpatPhase.answering);
      expect(NpatRules.letters, contains(state.letter));
      expect(state.usedLetters, [state.letter]);
      expect(state.answers, isEmpty);
      expect(engine.phaseOf(state), 'answering');
      expect(engine.roundNumberOf(state), 1);
      expect(engine.phaseDuration(state), NpatRules.answeringTime);
      expect(engine.roundPoints(state), isEmpty);
      expect(engine.isGameOver(state), isFalse);
      // Fixed countdown, not inactivity: players submitting never push it.
      expect(engine.restartsDeadlineOnAction, isFalse);
      // A player leaving changes nothing for this game.
      expect(engine.onPlayerLeft(state, 'ada'), same(state));

      final view = engine.viewFor(state, 'ada');
      expect(view.letter, state.letter);
      expect(view.roundNumber, 1);
      expect(view.totalRounds, NpatRules.roundsPerGame);
      expect(view.phase, NpatPhase.answering);
      expect(view.answers, isEmpty);
      expect(view.ownAnswers, isNull);
      expect(view.donePlayerIds, isEmpty);
      expect(view.votesToReject, 2);
    });

    test('refuses a single player', () {
      final engine = NpatEngine();
      expect(
        () => engine.start(_context(players: ['ada'])),
        throwsA(
          _ruleError('You need at least 2 players to start.'),
        ),
      );
    });

    test('is registered under its game id', () {
      final registry = GameRegistry.defaults();
      expect(registry.byId('npat'), isA<NpatEngine>());
      expect(registry.byId('other'), isNull);
    });
  });

  group('NpatEngine submitting answers', () {
    test('cleans, blanks and checks answers against the letter', () {
      final engine = NpatEngine(answeringDuration: const Duration(seconds: 5));
      final state = engine.start(_context());
      final letter = state.letter;

      final cleaned = engine.apply(
        state,
        'ada',
        SubmitAnswers(
          name: '  ${letter}ada   the  Great ',
          place: '   ',
          animal: '${letter.toLowerCase()}nt',
          thing: '${letter}pple',
        ),
      );
      final saved = cleaned.answers['ada']!;
      expect(saved.name, '${letter}ada the Great');
      expect(saved.place, '');
      expect(saved.animal, '${letter.toLowerCase()}nt');
      expect(saved.thing, '${letter}pple');

      final wrongLetter = letter == 'A' ? 'B' : 'A';
      expect(
        () => engine.apply(
          state,
          'ada',
          SubmitAnswers(
            name: '${wrongLetter}rong',
            place: '',
            animal: '',
            thing: '',
          ),
        ),
        throwsA(_ruleError('Answers must start with $letter.')),
      );
      expect(
        () => engine.apply(
          state,
          'ada',
          SubmitAnswers(
            name: letter + ('a' * NpatRules.maxAnswerLength),
            place: '',
            animal: '',
            thing: '',
          ),
        ),
        throwsA(
          _ruleError(
            'Keep each answer to ${NpatRules.maxAnswerLength} characters or fewer.',
          ),
        ),
      );
    });

    test('keeps other answers hidden while answering', () {
      final engine = NpatEngine();
      var state = engine.start(_context());
      final letter = state.letter;

      state = engine.apply(
        state,
        'ada',
        _submit(letter, name: 'ada', place: 'abuja', thing: 'apple'),
      );

      final ownView = engine.viewFor(state, 'ada');
      expect(ownView.ownAnswers?.name, '${letter}ada');
      expect(ownView.answers, isEmpty);
      expect(ownView.donePlayerIds, ['ada']);

      final otherView = engine.viewFor(state, 'tobi');
      expect(otherView.ownAnswers, isNull);
      expect(otherView.answers, isEmpty);
      expect(otherView.donePlayerIds, ['ada']);

      state = engine.apply(state, 'tobi', _submit(letter, name: 'tobi'));
      expect(state.phase, NpatPhase.answering);

      state = engine.apply(state, 'kemi', _submit(letter, name: 'kemi'));
      expect(state.phase, NpatPhase.review);
      expect(state.submitOrder, ['ada', 'tobi', 'kemi']);
    });

    test('replaces a resubmitted answer and lists the player once', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;

      var next = engine.apply(
        state,
        'ada',
        _submit(letter, name: 'first'),
      );
      next = engine.apply(
        next,
        'ada',
        _submit(letter, name: 'second'),
      );

      expect(next.answers['ada']?.name, '${letter}second');
      expect(next.submitOrder, ['ada']);
    });

    test('closes answers once review or results have started', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;
      final reviewing = engine.apply(
        engine.apply(
          engine.apply(state, 'ada', _submit(letter, name: 'ada')),
          'tobi',
          _submit(letter, name: 'tobi'),
        ),
        'kemi',
        _submit(letter, name: 'kemi'),
      );

      expect(
        () => engine.apply(reviewing, 'ada', _submit(letter, name: 'ada')),
        throwsA(_ruleError('Answers are closed for this round.')),
      );
    });

    test('rejects moves from someone not in the round', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      expect(
        () => engine.apply(
          state,
          'outsider',
          _submit(state.letter, name: 'ada'),
        ),
        throwsA(_ruleError('You are not in this round.')),
      );
    });
  });

  group('NpatEngine scoring', () {
    for (final duplicatePoints in [5, 0, -5]) {
      test('scores unique 10, shared $duplicatePoints and blank 0', () {
        final engine = NpatEngine();
        final state = engine.start(_context(duplicatePoints: duplicatePoints));
        final letter = state.letter;

        final reviewing = _submitAll(engine, state, _players, {
          'ada': _submit(
            letter,
            name: 'ada',
            place: 'abuja',
            animal: 'ant',
            thing: 'apple',
          ),
          'tobi': _submit(
            letter,
            name: 'ada',
            place: 'accra',
            animal: '',
            thing: 'apple',
          ),
          'kemi': _submit(
            letter,
            name: 'kemi',
            place: 'abidjan',
            animal: 'ape',
            thing: 'apple',
          ),
        });
        expect(reviewing.phase, NpatPhase.review);
        expect(engine.roundPoints(reviewing), isEmpty);

        final results = _finishReviewAll(engine, reviewing, _players);
        expect(results.phase, NpatPhase.results);

        var shared = duplicatePoints;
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

    test('ignores case and extra spaces when spotting duplicates', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;

      final reviewing = _submitAll(engine, state, _players, {
        'ada': _submit(letter, name: 'ada'),
        'tobi': SubmitAnswers(
          name: '  ${letter.toLowerCase()}ada  ',
          place: '',
          animal: '',
          thing: '',
        ),
        'kemi': _submit(letter, name: 'kemi'),
      });
      final results = _finishReviewAll(engine, reviewing, _players);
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

    test('blank answers score zero and can be rejected in review', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;
      final reviewing = _submitAll(engine, state, _players, {
        'ada': _submit(letter, name: 'ada'),
        'tobi': _submit(letter, name: 'tobi'),
        'kemi': _submit(letter, name: 'kemi'),
      });

      expect(
        () => engine.apply(
          reviewing,
          'tobi',
          VoteAnswer(
            authorId: 'ada',
            category: NpatCategory.place,
            reject: true,
          ),
        ),
        throwsA(_ruleError('That answer is not on the board.')),
      );

      final results = _finishReviewAll(engine, reviewing, _players);
      expect(engine.roundPoints(results), {'ada': 10, 'tobi': 10, 'kemi': 10});
    });
  });

  group('NpatEngine review', () {
    test('a majority removes an answer and the rest stay unique', () {
      final engine = NpatEngine();
      final four = ['ada', 'tobi', 'kemi', 'bola'];
      final state = engine.start(_context(players: four));
      final letter = state.letter;
      var reviewing = _submitAll(engine, state, four, {
        'ada': _submit(letter, name: 'ada'),
        'tobi': _submit(letter, name: 'tobi'),
        'kemi': _submit(letter, name: 'kemi'),
        'bola': _submit(letter, name: 'bola'),
      });
      expect((engine.viewFor(reviewing, 'ada')).votesToReject, 2);

      // One vote is not a majority of the three other players.
      reviewing = engine.apply(
        reviewing,
        'tobi',
        VoteAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      var view = engine.viewFor(reviewing, 'ada');
      expect(
        _answer(view, 'ada', NpatCategory.nameEntry).status,
        NpatAnswerStatus.pending,
      );
      expect(
        _answer(view, 'ada', NpatCategory.nameEntry).rejectVotes,
        1,
      );
      expect(
        _answer(view, 'ada', NpatCategory.nameEntry).yourVote,
        isFalse,
      );

      // Two votes reject it.
      reviewing = engine.apply(
        reviewing,
        'kemi',
        VoteAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      view = engine.viewFor(reviewing, 'kemi');
      final adaName = _answer(view, 'ada', NpatCategory.nameEntry);
      expect(adaName.status, NpatAnswerStatus.rejected);
      expect(adaName.rejectVotes, 2);
      expect(adaName.yourVote, isTrue);

      // Changing a vote brings it back.
      reviewing = engine.apply(
        reviewing,
        'kemi',
        VoteAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: false,
        ),
      );
      view = engine.viewFor(reviewing, 'kemi');
      expect(
        _answer(view, 'ada', NpatCategory.nameEntry).status,
        NpatAnswerStatus.pending,
      );
      expect(
        _answer(view, 'ada', NpatCategory.nameEntry).rejectVotes,
        1,
      );

      reviewing = engine.apply(
        reviewing,
        'kemi',
        VoteAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      final results = _finishReviewAll(engine, reviewing, four);
      expect(engine.roundPoints(results), {
        'ada': 0,
        'tobi': 10,
        'kemi': 10,
        'bola': 10,
      });
      final resultsView = engine.viewFor(results, 'bola');
      final rejected = _answer(resultsView, 'ada', NpatCategory.nameEntry);
      expect(rejected.status, NpatAnswerStatus.rejected);
      expect(rejected.points, 0);
    });

    test('with two players one vote from the other removes the answer', () {
      final engine = NpatEngine();
      final two = ['ada', 'tobi'];
      final state = engine.start(_context(players: two));
      final letter = state.letter;
      var reviewing = _submitAll(engine, state, two, {
        'ada': _submit(letter, name: 'ada'),
        'tobi': _submit(letter, name: 'tobi'),
      });
      expect((engine.viewFor(reviewing, 'ada')).votesToReject, 1);
      reviewing = engine.apply(
        reviewing,
        'tobi',
        VoteAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      final results = _finishReviewAll(engine, reviewing, two);
      expect(engine.roundPoints(results), {'ada': 0, 'tobi': 10});
    });

    test('a rejected duplicate leaves the other answer unique', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;
      var reviewing = _submitAll(engine, state, _players, {
        'ada': _submit(letter, name: 'same'),
        'tobi': _submit(letter, name: 'same'),
        'kemi': _submit(letter, name: 'kemi'),
      });
      // Three players: two of the other players voting an answer out rejects it.
      reviewing = engine.apply(
        reviewing,
        'tobi',
        VoteAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      reviewing = engine.apply(
        reviewing,
        'kemi',
        VoteAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );
      final results = _finishReviewAll(engine, reviewing, _players);
      final view = engine.viewFor(results, 'ada');
      expect(
        _answer(view, 'ada', NpatCategory.nameEntry).points,
        0,
      );
      expect(
        _answer(view, 'tobi', NpatCategory.nameEntry).status,
        NpatAnswerStatus.unique,
      );
      expect(
        _answer(view, 'tobi', NpatCategory.nameEntry).points,
        10,
      );
    });

    test('rules out self votes, finished players and closed phases', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;
      final reviewing = _submitAll(engine, state, _players, {
        'ada': _submit(letter, name: 'ada'),
        'tobi': _submit(letter, name: 'tobi'),
        'kemi': _submit(letter, name: 'kemi'),
      });

      expect(
        () => engine.apply(
          reviewing,
          'ada',
          VoteAnswer(
            authorId: 'ada',
            category: NpatCategory.nameEntry,
            reject: true,
          ),
        ),
        throwsA(_ruleError('You cannot vote on your own answer.')),
      );
      expect(
        () => engine.apply(
          reviewing,
          'ada',
          VoteAnswer(
            authorId: 'ghost',
            category: NpatCategory.nameEntry,
            reject: true,
          ),
        ),
        throwsA(_ruleError('That answer is not on the board.')),
      );

      final done = engine.apply(reviewing, 'ada', FinishReview());
      expect(engine.apply(done, 'ada', FinishReview()), same(done));
      expect(
        () => engine.apply(
          done,
          'ada',
          VoteAnswer(
            authorId: 'tobi',
            category: NpatCategory.nameEntry,
            reject: true,
          ),
        ),
        throwsA(_ruleError('You have already finished reviewing.')),
      );

      expect(
        () => engine.apply(state, 'ada', FinishReview()),
        throwsA(_ruleError('There is no review to finish.')),
      );
      final results = _finishReviewAll(engine, reviewing, _players);
      expect(
        () => engine.apply(
          results,
          'ada',
          VoteAnswer(
            authorId: 'tobi',
            category: NpatCategory.nameEntry,
            reject: true,
          ),
        ),
        throwsA(_ruleError('Voting is only open during review.')),
      );
    });

    test('review shows who is done voting and results shows none', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;
      var reviewing = _submitAll(engine, state, _players, {
        'ada': _submit(letter, name: 'ada'),
        'tobi': _submit(letter, name: 'tobi'),
        'kemi': _submit(letter, name: 'kemi'),
      });
      reviewing = engine.apply(reviewing, 'tobi', FinishReview());
      reviewing = engine.apply(reviewing, 'ada', FinishReview());

      final view = engine.viewFor(reviewing, 'kemi');
      expect(view.donePlayerIds, ['ada', 'tobi']);
      expect(view.phase, NpatPhase.review);

      final results = engine.apply(reviewing, 'kemi', FinishReview());
      expect(results.phase, NpatPhase.results);
      final resultsView = engine.viewFor(results, 'kemi');
      expect(resultsView.phase, NpatPhase.results);
      expect(resultsView.donePlayerIds, isEmpty);
      expect(resultsView.ownAnswers, isNull);
      expect(engine.phaseDuration(results), isNull);
      expect(engine.isGameOver(results), isFalse);
    });
  });

  group('NpatEngine timeouts and rounds', () {
    test('timeout closes answering into review, keeping answers so far', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;
      final submitted = engine.apply(
        state,
        'ada',
        _submit(letter, name: 'ada', place: 'abuja'),
      );

      final reviewing = engine.onTimeout(submitted);
      expect(reviewing.phase, NpatPhase.review);
      expect(reviewing.answers.keys, ['ada']);
      expect(engine.phaseDuration(reviewing), NpatRules.reviewTime);

      final view = engine.viewFor(reviewing, 'tobi');
      expect(view.answers, hasLength(12));
      expect(view.donePlayerIds, isEmpty);
      expect(_answer(view, 'ada', NpatCategory.nameEntry).text, '${letter}ada');
      expect(
        _answer(view, 'tobi', NpatCategory.nameEntry).status,
        NpatAnswerStatus.blank,
      );
    });

    test('timeout closes review into results and leaves results alone', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;
      final reviewing = engine.onTimeout(
        engine.apply(state, 'ada', _submit(letter, name: 'ada')),
      );
      final results = engine.onTimeout(reviewing);

      expect(results.phase, NpatPhase.results);
      expect(engine.roundPoints(results), {'ada': 10, 'tobi': 0, 'kemi': 0});
      expect(engine.phaseDuration(results), isNull);
      expect(engine.encode(engine.onTimeout(results)), engine.encode(results));
    });

    test('next round picks an unused letter and clears the board', () {
      final engine = NpatEngine(totalRounds: 2);
      final context = _context(seed: 11);
      final state = engine.start(context);
      final firstLetter = state.letter;

      expect(
        () => engine.nextRound(state, context),
        throwsA(_ruleError('Finish the current round first.')),
      );

      final results = _finishReviewAll(
        engine,
        _submitAll(engine, state, _players, {
          'ada': _submit(firstLetter, name: 'ada'),
          'tobi': _submit(firstLetter, name: 'tobi'),
          'kemi': _submit(firstLetter, name: 'kemi'),
        }),
        _players,
      );
      final next = engine.nextRound(results, context);
      expect(next.roundNumber, 2);
      expect(next.phase, NpatPhase.answering);
      expect(next.letter, isNot(firstLetter));
      expect(next.usedLetters, containsAll([firstLetter, next.letter]));
      expect(next.usedLetters, hasLength(2));
      expect(next.answers, isEmpty);
      expect(next.votes, isEmpty);
      expect(next.roundPoints, isEmpty);
      expect(engine.isGameOver(next), isFalse);

      final lastResults = _finishReviewAll(
        engine,
        _submitAll(engine, next, _players, {
          'ada': _submit(next.letter, name: 'ada'),
          'tobi': _submit(next.letter, name: 'tobi'),
          'kemi': _submit(next.letter, name: 'kemi'),
        }),
        _players,
      );
      expect(engine.isGameOver(lastResults), isTrue);
      expect(
        () => engine.nextRound(lastResults, context),
        throwsA(_ruleError('The game is over.')),
      );
    });

    test('a full game draws a fresh letter every round', () {
      final engine = NpatEngine();
      final context = _context(seed: 3);
      var state = engine.start(context);
      final letters = <String>{state.letter};

      for (var round = 1; round <= NpatRules.roundsPerGame; round++) {
        final results = _finishReviewAll(
          engine,
          _submitAll(engine, state, _players, {
            'ada': _submit(state.letter, name: 'ada'),
            'tobi': _submit(state.letter, name: 'tobi'),
            'kemi': _submit(state.letter, name: 'kemi'),
          }),
          _players,
        );
        expect(engine.isGameOver(results), round == NpatRules.roundsPerGame);
        if (round == NpatRules.roundsPerGame) break;
        state = engine.nextRound(results, context);
        expect(letters.add(state.letter), isTrue);
        expect(state.usedLetters, letters.toList());
      }
      expect(letters, hasLength(NpatRules.roundsPerGame));
    });
  });

  group('NpatEngine encoding', () {
    test('round-trips state through JSON with votes and points', () {
      final engine = NpatEngine();
      final state = engine.start(_context());
      final letter = state.letter;
      var reviewing = _submitAll(engine, state, _players, {
        'ada': _submit(letter, name: 'ada'),
        'tobi': _submit(letter, name: 'tobi', place: 'accra'),
        'kemi': _submit(letter, name: 'kemi'),
      });
      reviewing = engine.apply(
        reviewing,
        'tobi',
        VoteAnswer(
          authorId: 'ada',
          category: NpatCategory.nameEntry,
          reject: true,
        ),
      );

      final encoded = jsonEncode(engine.encode(reviewing));
      final decoded = engine.decode(
        jsonDecode(encoded) as Map<String, dynamic>,
      );
      expect(encoded, jsonEncode(engine.encode(decoded)));
      expect(decoded.phase, NpatPhase.review);
      expect(decoded.votes['tobi']?['ada']?[NpatCategory.nameEntry], isTrue);

      final view = engine.viewFor(decoded, 'tobi');
      expect(_answer(view, 'ada', NpatCategory.nameEntry).yourVote, isTrue);
      expect(_answer(view, 'tobi', NpatCategory.place).text, '${letter}accra');

      final results = _finishReviewAll(engine, decoded, _players);
      final reDecoded = engine.decode(
        jsonDecode(jsonEncode(engine.encode(results))) as Map<String, dynamic>,
      );
      expect(engine.roundPoints(reDecoded), engine.roundPoints(results));
    });
  });
}
