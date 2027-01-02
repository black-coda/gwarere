import '../../generated/protocol.dart';
import '../game_engine.dart';
import 'xo_rules.dart';
import 'xo_state.dart';

/// X and O: two players take turns on a 3×3 board, X first, and three in
/// a row takes the match. One game is the best of five matches — win 10,
/// draw 5, loss 0 — with the mark and the first move swapping every
/// match. Whoever runs out of time on their move forfeits the match.
class XoEngine implements GameEngine<XoState> {
  XoEngine({
    this.moveDuration = XoRules.moveTime,
    this.totalRounds = XoRules.roundsPerGame,
  });

  final Duration moveDuration;
  final int totalRounds;

  /// The eight lines that take a match: three rows, three columns and
  /// the two diagonals, as indexes into the board.
  static const List<List<int>> _lines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  @override
  String get id => XoRules.gameId;

  @override
  int get minPlayers => XoRules.minPlayers;

  // The timer restarts with every move: a player thinking through their
  // turn is never raced, an absent one still is.
  @override
  bool get restartsDeadlineOnAction => true;

  // X and O has no role to hand over: a leaver's marks stay on the board
  // and the match plays on — or times out — without them.
  @override
  XoState onPlayerLeft(XoState state, String playerId) => state;

  @override
  XoState start(GameContext context) {
    _requireTwoPlayers(context.playerIds.length);
    return _openMatch(1, context.playerIds);
  }

  @override
  XoState nextRound(XoState state, GameContext context) {
    if (state.phase != XoPhase.results) {
      throw const GameRuleException('Finish the current match first.');
    }
    if (state.roundNumber >= totalRounds) {
      throw const GameRuleException('The game is over.');
    }
    _requireTwoPlayers(context.playerIds.length);
    return _openMatch(state.roundNumber + 1, context.playerIds);
  }

  /// The first match starts with the first joiner as X; the mark and the
  /// first move swap with every match, so over a game both play X as
  /// often as the odd number of matches allows.
  XoState _openMatch(int roundNumber, List<String> playerIds) {
    final xId = roundNumber.isOdd ? playerIds.first : playerIds.last;
    return XoState(
      roundNumber: roundNumber,
      phase: XoPhase.playing,
      playerIds: List.unmodifiable(playerIds),
      board: List.filled(XoRules.cells, 0),
      xId: xId,
      toMoveId: xId,
      winnerId: null,
      roundPoints: const {},
    );
  }

  @override
  XoState apply(XoState state, String playerId, PlayerAction action) {
    if (!state.playerIds.contains(playerId)) {
      throw const GameRuleException('You are not in this round.');
    }
    return switch (action) {
      PlaceMark() => _place(state, playerId, action),
      _ => throw const GameRuleException(
        'That move does not belong to this game.',
      ),
    };
  }

  XoState _place(XoState state, String playerId, PlaceMark action) {
    if (state.phase != XoPhase.playing) {
      throw const GameRuleException('This match is over.');
    }
    if (state.toMoveId != playerId) {
      throw const GameRuleException('It is not your turn.');
    }
    final cell = action.cell;
    if (cell < 0 || cell >= XoRules.cells) {
      throw const GameRuleException('Pick one of the nine squares.');
    }
    if (state.board[cell] != 0) {
      throw const GameRuleException('That square is taken.');
    }

    final mark = playerId == state.xId ? 1 : 2;
    final board = List<int>.of(state.board)..[cell] = mark;

    if (_lineThrough(board, mark)) {
      return _decided(state.copyWith(board: board), winner: playerId);
    }
    if (!board.contains(0)) {
      // A full board with no line: both players take the draw's points.
      return _decided(state.copyWith(board: board), winner: null);
    }
    return state.copyWith(
      board: board,
      toMoveId: state.playerIds.firstWhere((id) => id != playerId),
    );
  }

  /// Closes the match: the winner takes [XoRules.winPoints], the loser
  /// none, and a draw pays both [XoRules.drawPoints].
  XoState _decided(XoState state, {required String? winner}) {
    final points = <String, int>{
      for (final id in state.playerIds)
        id: winner == null
            ? XoRules.drawPoints
            : id == winner
            ? XoRules.winPoints
            : XoRules.lossPoints,
    };
    return state.copyWith(
      phase: XoPhase.results,
      toMoveId: null,
      winnerId: winner,
      roundPoints: Map.unmodifiable(points),
    );
  }

  bool _lineThrough(List<int> board, int mark) {
    for (final line in _lines) {
      if (board[line[0]] == mark &&
          board[line[1]] == mark &&
          board[line[2]] == mark) {
        return true;
      }
    }
    return false;
  }

  @override
  XoState onTimeout(XoState state) {
    // Results waits for the host, so only a live match can be timed out —
    // and then it is the player to move who ran out of time, handing the
    // match to their opponent.
    if (state.phase != XoPhase.playing) return state;
    final toMove = state.toMoveId;
    if (toMove == null) return state;
    final opponent = state.playerIds.firstWhere((id) => id != toMove);
    return _decided(state, winner: opponent);
  }

  @override
  XoView viewFor(XoState state, String playerId) {
    return XoView(
      roundNumber: state.roundNumber,
      totalRounds: totalRounds,
      phase: state.phase,
      board: List.unmodifiable(state.board),
      xId: state.xId,
      toMoveId: state.toMoveId,
      winnerId: state.winnerId,
      roundPoints: state.phase == XoPhase.results
          ? state.roundPoints
          : const <String, int>{},
    );
  }

  @override
  Map<String, dynamic> encode(XoState state) => state.toJson();

  @override
  XoState decode(Map<String, dynamic> json) => XoState.fromJson(json);

  @override
  String phaseOf(XoState state) => state.phase.name;

  @override
  int roundNumberOf(XoState state) => state.roundNumber;

  @override
  Duration? phaseDuration(XoState state) {
    return switch (state.phase) {
      XoPhase.playing => moveDuration,
      XoPhase.results => null,
    };
  }

  @override
  Map<String, int> roundPoints(XoState state) {
    if (state.phase != XoPhase.results) return const {};
    return state.roundPoints;
  }

  @override
  bool isGameOver(XoState state) {
    return state.phase == XoPhase.results && state.roundNumber >= totalRounds;
  }

  void _requireTwoPlayers(int count) {
    if (count != XoRules.maxPlayers) {
      throw const GameRuleException('X and O is a two-player game.');
    }
  }
}
