import 'dart:convert';
import 'dart:math';

import 'package:gwarere_server/src/games/game_engine.dart';
import 'package:gwarere_server/src/games/game_registry.dart';
import 'package:gwarere_server/src/games/npat/npat_engine.dart';
import 'package:gwarere_server/src/games/og/og_engine.dart';
import 'package:gwarere_server/src/games/xo/xo_engine.dart';
import 'package:gwarere_server/src/games/xo/xo_rules.dart';
import 'package:gwarere_server/src/games/xo/xo_state.dart';
import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:test/test.dart';

const _players = ['ada', 'tobi'];

GameContext _context({List<String> players = _players, int seed = 7}) {
  return GameContext(
    playerIds: players,
    duplicatePoints: 5,
    random: Random(seed),
  );
}

Matcher _ruleError(String message) {
  return isA<GameRuleException>().having((e) => e.message, 'message', message);
}

/// Plays [cells] in order, alternating ada (X) and tobi (O) from a fresh
/// match, and returns the state the sequence leaves behind.
XoState _play(XoEngine engine, List<int> cells) {
  var state = engine.start(_context());
  for (final (index, cell) in cells.indexed) {
    final player = index.isEven ? 'ada' : 'tobi';
    state = engine.apply(state, player, PlaceMark(cell: cell));
  }
  return state;
}

void main() {
  group('XoEngine setup', () {
    test('starts match one with the first joiner as X and to move', () {
      final engine = XoEngine();
      final state = engine.start(_context());

      expect(state.roundNumber, 1);
      expect(state.phase, XoPhase.playing);
      expect(state.playerIds, ['ada', 'tobi']);
      expect(state.board, List.filled(9, 0));
      expect(state.xId, 'ada');
      expect(state.toMoveId, 'ada');
      expect(state.winnerId, isNull);
      expect(state.roundPoints, isEmpty);
      expect(engine.phaseOf(state), 'playing');
      expect(engine.roundNumberOf(state), 1);
      // Every move restarts the turn timer, so it reads as a per-move
      // clock rather than a countdown a busy player could run out of.
      expect(engine.phaseDuration(state), XoRules.moveTime);
      expect(engine.restartsDeadlineOnAction, isTrue);
      expect(engine.roundPoints(state), isEmpty);
      expect(engine.isGameOver(state), isFalse);

      final view = engine.viewFor(state, 'tobi');
      expect(view.roundNumber, 1);
      expect(view.totalRounds, XoRules.roundsPerGame);
      expect(view.phase, XoPhase.playing);
      expect(view.board, List.filled(9, 0));
      expect(view.xId, 'ada');
      expect(view.toMoveId, 'ada');
      expect(view.winnerId, isNull);
      expect(view.roundPoints, isEmpty);
    });

    test('refuses any room that is not exactly two players', () {
      final engine = XoEngine();
      expect(
        () => engine.start(_context(players: ['ada'])),
        throwsA(_ruleError('X and O is a two-player game.')),
      );
      expect(
        () => engine.start(_context(players: ['ada', 'tobi', 'kemi'])),
        throwsA(_ruleError('X and O is a two-player game.')),
      );
    });

    test('is registered under its game id', () {
      final registry = GameRegistry.defaults();
      expect(registry.byId('xo'), isA<XoEngine>());
      expect(registry.byId('og'), isA<OgEngine>());
      expect(registry.byId('npat'), isA<NpatEngine>());
      expect(registry.byId('other'), isNull);
    });
  });

  group('XoEngine placing marks', () {
    test('players alternate turns on the board', () {
      final engine = XoEngine();
      var state = engine.start(_context());

      state = engine.apply(state, 'ada', PlaceMark(cell: 0));
      expect(state.board[0], 1);
      expect(state.toMoveId, 'tobi');
      expect(state.phase, XoPhase.playing);

      state = engine.apply(state, 'tobi', PlaceMark(cell: 4));
      expect(state.board[4], 2);
      expect(state.toMoveId, 'ada');

      final view = engine.viewFor(state, 'ada');
      expect(view.board[0], 1);
      expect(view.board[4], 2);
      expect(view.toMoveId, 'ada');
      expect(view.xId, 'ada');
    });

    test('only the player to move may place, and only on an empty square', () {
      final engine = XoEngine();
      final open = engine.start(_context());
      expect(
        () => engine.apply(open, 'tobi', PlaceMark(cell: 0)),
        throwsA(_ruleError('It is not your turn.')),
      );

      final afterX = engine.apply(open, 'ada', PlaceMark(cell: 0));
      expect(
        () => engine.apply(afterX, 'ada', PlaceMark(cell: 1)),
        throwsA(_ruleError('It is not your turn.')),
      );
      expect(
        () => engine.apply(afterX, 'tobi', PlaceMark(cell: 0)),
        throwsA(_ruleError('That square is taken.')),
      );
    });

    test('rules out strangers, bad squares and foreign moves', () {
      final engine = XoEngine();
      final state = engine.start(_context());

      expect(
        () => engine.apply(state, 'ghost', PlaceMark(cell: 0)),
        throwsA(_ruleError('You are not in this round.')),
      );
      expect(
        () => engine.apply(state, 'ada', PlaceMark(cell: -1)),
        throwsA(_ruleError('Pick one of the nine squares.')),
      );
      expect(
        () => engine.apply(state, 'ada', PlaceMark(cell: 9)),
        throwsA(_ruleError('Pick one of the nine squares.')),
      );
      expect(
        () => engine.apply(state, 'ada', PickLetter(letter: 'A')),
        throwsA(_ruleError('That move does not belong to this game.')),
      );
    });

    test('no move lands once the match is decided', () {
      final engine = XoEngine();
      final results = _play(engine, [0, 3, 1, 4, 2]);
      expect(results.phase, XoPhase.results);

      expect(
        () => engine.apply(results, 'tobi', PlaceMark(cell: 5)),
        throwsA(_ruleError('This match is over.')),
      );
    });
  });

  group('XoEngine deciding a match', () {
    test('three in a row wins the match for ten points', () {
      final engine = XoEngine();
      // ada takes the top row while tobi works down the middle.
      final results = _play(engine, [0, 3, 1, 4, 2]);

      expect(results.phase, XoPhase.results);
      expect(results.winnerId, 'ada');
      expect(results.toMoveId, isNull);
      expect(engine.roundPoints(results), {'ada': 10, 'tobi': 0});
      expect(engine.phaseDuration(results), isNull);
      expect(engine.isGameOver(results), isFalse);

      final view = engine.viewFor(results, 'tobi');
      expect(view.phase, XoPhase.results);
      expect(view.winnerId, 'ada');
      expect(view.roundPoints, {'ada': 10, 'tobi': 0});
    });

    test('columns and diagonals count as a line too', () {
      final engine = XoEngine();

      // Left column for ada: 0, 3, 6 against tobi's 1, 4.
      final column = _play(engine, [0, 1, 3, 4, 6]);
      expect(column.winnerId, 'ada');

      // Main diagonal for ada: 0, 4, 8 against tobi's 1, 2.
      final diagonal = _play(engine, [0, 1, 4, 2, 8]);
      expect(diagonal.winnerId, 'ada');

      // And the opponent can take one: tobi (O) builds the right column
      // while ada wastes moves along the top row.
      final lost = _play(engine, [0, 2, 1, 5, 3, 8]);
      expect(lost.winnerId, 'tobi');
      expect(engine.roundPoints(lost), {'ada': 0, 'tobi': 10});
    });

    test('a full board with no line is a draw worth five each', () {
      final engine = XoEngine();
      final results = _play(engine, [0, 1, 2, 4, 3, 5, 7, 6, 8]);

      expect(results.phase, XoPhase.results);
      expect(results.winnerId, isNull);
      expect(results.board.every((cell) => cell != 0), isTrue);
      expect(engine.roundPoints(results), {'ada': 5, 'tobi': 5});
    });
  });

  group('XoEngine timeouts', () {
    test('running out of time on your move forfeits the match', () {
      final engine = XoEngine();
      final state = engine.start(_context());

      // It is ada's move: the silent player is the one who forfeits.
      final results = engine.onTimeout(state);
      expect(results.phase, XoPhase.results);
      expect(results.winnerId, 'tobi');
      expect(engine.roundPoints(results), {'ada': 0, 'tobi': 10});
      expect(engine.phaseDuration(results), isNull);
    });

    test('after a move the timeout falls on whoever is to move next', () {
      final engine = XoEngine();
      final afterX = engine.apply(
        engine.start(_context()),
        'ada',
        PlaceMark(cell: 0),
      );

      final results = engine.onTimeout(afterX);
      expect(results.winnerId, 'ada');
      expect(engine.roundPoints(results), {'ada': 10, 'tobi': 0});
    });

    test('results has no timer, so a timeout changes nothing', () {
      final engine = XoEngine();
      final results = _play(engine, [0, 3, 1, 4, 2]);
      expect(engine.onTimeout(results), same(results));
    });
  });

  group('XoEngine matches and the game', () {
    test('next match swaps the mark and clears the board', () {
      final engine = XoEngine();
      final context = _context();
      final results = _play(engine, [0, 3, 1, 4, 2]);

      final next = engine.nextRound(results, context);
      expect(next.roundNumber, 2);
      expect(next.phase, XoPhase.playing);
      expect(next.board, List.filled(9, 0));
      expect(next.roundPoints, isEmpty);
      expect(next.winnerId, isNull);
      // The join order decides nothing now: match two starts with the
      // second joiner as X, so both play X over the game.
      expect(next.xId, 'tobi');
      expect(next.toMoveId, 'tobi');

      final third = engine.nextRound(
        _play(engine, [0, 3, 1, 4, 2]).copyWith(roundNumber: 2),
        context,
      );
      expect(third.xId, 'ada');
    });

    test('refuses to advance before results or after the last match', () {
      final engine = XoEngine();
      final context = _context();
      final open = engine.start(context);
      expect(
        () => engine.nextRound(open, context),
        throwsA(_ruleError('Finish the current match first.')),
      );
      // Even between matches, a room that lost its second player cannot
      // carry on.
      final results = _play(engine, [0, 3, 1, 4, 2]);
      expect(
        () => engine.nextRound(results, _context(players: ['ada'])),
        throwsA(_ruleError('X and O is a two-player game.')),
      );

      final lastMatch = engine.nextRound(
        _play(engine, [0, 3, 1, 4, 2]).copyWith(roundNumber: 4),
        context,
      );
      final lastResults = engine.onTimeout(lastMatch);
      expect(lastResults.roundNumber, 5);
      expect(engine.isGameOver(lastResults), isTrue);
      expect(
        () => engine.nextRound(lastResults, context),
        throwsA(_ruleError('The game is over.')),
      );
    });

    test('five decided matches close the game', () {
      final engine = XoEngine();
      var state = engine.start(_context());

      for (var match = 1; match <= XoRules.roundsPerGame; match++) {
        expect(state.roundNumber, match);
        expect(engine.isGameOver(state), isFalse);
        final results = engine.onTimeout(state);
        expect(engine.isGameOver(results), match == XoRules.roundsPerGame);
        if (match == XoRules.roundsPerGame) break;
        state = engine.nextRound(results, _context());
      }
    });
  });

  group('XoEngine players leaving', () {
    test('a leaver keeps their marks on the board', () {
      final engine = XoEngine();
      final afterX = engine.apply(
        engine.start(_context()),
        'ada',
        PlaceMark(cell: 0),
      );

      final withoutAda = engine.onPlayerLeft(afterX, 'ada');
      expect(withoutAda, same(afterX));
      // The match plays on: it is still ada's mark on the board and
      // tobi's move, and the timer decides the rest.
      expect(withoutAda.board[0], 1);
      expect(withoutAda.toMoveId, 'tobi');
    });
  });

  group('XoEngine encoding', () {
    test('round-trips state through JSON', () {
      final engine = XoEngine();
      final results = _play(engine, [0, 3, 1, 4, 2]);

      final encoded = jsonEncode(engine.encode(results));
      final decoded = engine.decode(
        jsonDecode(encoded) as Map<String, dynamic>,
      );
      expect(encoded, jsonEncode(engine.encode(decoded)));
      expect(decoded.roundNumber, results.roundNumber);
      expect(decoded.phase, XoPhase.results);
      expect(decoded.board, results.board);
      expect(decoded.xId, 'ada');
      expect(decoded.toMoveId, isNull);
      expect(decoded.winnerId, 'ada');
      expect(decoded.roundPoints, {'ada': 10, 'tobi': 0});
      expect(engine.roundPoints(decoded), engine.roundPoints(results));
      expect(engine.viewFor(decoded, 'tobi').winnerId, 'ada');
    });
  });
}
