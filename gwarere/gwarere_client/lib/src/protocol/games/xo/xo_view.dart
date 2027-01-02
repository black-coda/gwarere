/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

part of '../game_view.dart';

/// One player's view of an X and O match: the board, whose turn it is
/// and what the match has scored so far.
abstract class XoView extends _iv35mfmj.GameView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  XoView._({
    required this.roundNumber,
    required this.totalRounds,
    required this.phase,
    required this.board,
    required this.xId,
    this.toMoveId,
    this.winnerId,
    required this.roundPoints,
  });

  factory XoView({
    required int roundNumber,
    required int totalRounds,
    required _i0wo963n.XoPhase phase,
    required List<int> board,
    required String xId,
    String? toMoveId,
    String? winnerId,
    required Map<String, int> roundPoints,
  }) = _XoViewImpl;

  factory XoView.fromJson(Map<String, dynamic> jsonSerialization) {
    return XoView(
      roundNumber: jsonSerialization['roundNumber'] as int,
      totalRounds: jsonSerialization['totalRounds'] as int,
      phase: _i0wo963n.XoPhase.fromJson((jsonSerialization['phase'] as String)),
      board: _i7ldh2n2.Protocol().deserialize<List<int>>(
        jsonSerialization['board'],
      ),
      xId: jsonSerialization['xId'] as String,
      toMoveId: jsonSerialization['toMoveId'] as String?,
      winnerId: jsonSerialization['winnerId'] as String?,
      roundPoints: _i7ldh2n2.Protocol().deserialize<Map<String, int>>(
        jsonSerialization['roundPoints'],
      ),
    );
  }

  int roundNumber;

  int totalRounds;

  _i0wo963n.XoPhase phase;

  /// The nine squares in reading order: 0 empty, 1 X, 2 O.
  List<int> board;

  /// Who plays X this match — and so who moves first.
  String xId;

  /// The player to move while the match is on; null once it is decided.
  String? toMoveId;

  /// Who won the match; null while it is open, and for a drawn one.
  String? winnerId;

  /// Points each player earned this match; empty until results.
  Map<String, int> roundPoints;

  /// Returns a shallow copy of this [XoView]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  XoView copyWith({
    int? roundNumber,
    int? totalRounds,
    _i0wo963n.XoPhase? phase,
    List<int>? board,
    String? xId,
    String? toMoveId,
    String? winnerId,
    Map<String, int>? roundPoints,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'XoView',
      'roundNumber': roundNumber,
      'totalRounds': totalRounds,
      'phase': phase.toJson(),
      'board': board.toJson(),
      'xId': xId,
      if (toMoveId != null) 'toMoveId': toMoveId,
      if (winnerId != null) 'winnerId': winnerId,
      'roundPoints': roundPoints.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'XoView',
      'roundNumber': roundNumber,
      'totalRounds': totalRounds,
      'phase': phase.toJson(),
      'board': board.toJson(),
      'xId': xId,
      if (toMoveId != null) 'toMoveId': toMoveId,
      if (winnerId != null) 'winnerId': winnerId,
      'roundPoints': roundPoints.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _XoViewImpl extends XoView {
  _XoViewImpl({
    required int roundNumber,
    required int totalRounds,
    required _i0wo963n.XoPhase phase,
    required List<int> board,
    required String xId,
    String? toMoveId,
    String? winnerId,
    required Map<String, int> roundPoints,
  }) : super._(
         roundNumber: roundNumber,
         totalRounds: totalRounds,
         phase: phase,
         board: board,
         xId: xId,
         toMoveId: toMoveId,
         winnerId: winnerId,
         roundPoints: roundPoints,
       );

  /// Returns a shallow copy of this [XoView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  XoView copyWith({
    int? roundNumber,
    int? totalRounds,
    _i0wo963n.XoPhase? phase,
    List<int>? board,
    String? xId,
    Object? toMoveId = _Undefined,
    Object? winnerId = _Undefined,
    Map<String, int>? roundPoints,
  }) {
    return XoView(
      roundNumber: roundNumber ?? this.roundNumber,
      totalRounds: totalRounds ?? this.totalRounds,
      phase: phase ?? this.phase,
      board: board ?? this.board.map((e0) => e0).toList(),
      xId: xId ?? this.xId,
      toMoveId: toMoveId is String? ? toMoveId : this.toMoveId,
      winnerId: winnerId is String? ? winnerId : this.winnerId,
      roundPoints:
          roundPoints ??
          this.roundPoints.map(
            (
              key0,
              value0,
            ) => MapEntry(
              key0,
              value0,
            ),
          ),
    );
  }
}
