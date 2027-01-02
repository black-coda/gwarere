import '../../generated/protocol.dart';

/// Everything one X and O match keeps between moves.
///
/// The state is stored in `Round.stateJson` through [toJson] and [fromJson],
/// so the game needs no new table. A round of this game is one match of
/// the best of five: [roundNumber] counts matches, [board] holds the nine
/// squares and [xId] names the player who plays X — and moves first — in
/// this match, so the mark and the first move swap with every match.
class XoState {
  XoState({
    required this.roundNumber,
    required this.phase,
    required this.playerIds,
    required this.board,
    required this.xId,
    required this.toMoveId,
    required this.winnerId,
    required this.roundPoints,
  });

  final int roundNumber;
  final XoPhase phase;

  /// The two players taking part, in join order.
  final List<String> playerIds;

  /// The nine squares in reading order: 0 empty, 1 X, 2 O.
  final List<int> board;

  /// Who plays X in this match; the other player plays O.
  final String xId;

  /// The player to move while the match is on, null once it is decided.
  final String? toMoveId;

  /// Who won this match; null while it is open, and for a drawn one.
  final String? winnerId;

  /// Points earned this match, filled once the phase reaches results.
  final Map<String, int> roundPoints;

  XoState copyWith({
    int? roundNumber,
    XoPhase? phase,
    List<String>? playerIds,
    List<int>? board,
    String? xId,
    Object? toMoveId = _unset,
    Object? winnerId = _unset,
    Map<String, int>? roundPoints,
  }) {
    return XoState(
      roundNumber: roundNumber ?? this.roundNumber,
      phase: phase ?? this.phase,
      playerIds: playerIds ?? this.playerIds,
      board: board ?? this.board,
      xId: xId ?? this.xId,
      toMoveId: identical(toMoveId, _unset)
          ? this.toMoveId
          : toMoveId as String?,
      winnerId: identical(winnerId, _unset)
          ? this.winnerId
          : winnerId as String?,
      roundPoints: roundPoints ?? this.roundPoints,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'roundNumber': roundNumber,
      'phase': phase.toJson(),
      'playerIds': playerIds,
      'board': board,
      'xId': xId,
      'toMoveId': toMoveId,
      'winnerId': winnerId,
      'roundPoints': roundPoints,
    };
  }

  static XoState fromJson(Map<String, dynamic> json) {
    final rawRoundPoints =
        json['roundPoints'] as Map<String, dynamic>? ?? const {};

    return XoState(
      roundNumber: json['roundNumber'] as int,
      phase: XoPhase.fromJson(json['phase'] as String),
      playerIds: (json['playerIds'] as List<dynamic>).cast<String>(),
      board: (json['board'] as List<dynamic>).cast<int>(),
      xId: json['xId'] as String,
      toMoveId: json['toMoveId'] as String?,
      winnerId: json['winnerId'] as String?,
      roundPoints: {
        for (final entry in rawRoundPoints.entries)
          entry.key: entry.value as int,
      },
    );
  }
}

const Object _unset = Object();
