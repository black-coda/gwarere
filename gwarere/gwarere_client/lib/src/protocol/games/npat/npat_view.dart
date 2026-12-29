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

/// One player's view of a Name Place Animal Thing round. Other players'
/// answers stay hidden until review.
abstract class NpatView extends _iv35mfmj.GameView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  NpatView._({
    required this.roundNumber,
    required this.totalRounds,
    required this.letter,
    required this.phase,
    required this.answers,
    required this.donePlayerIds,
    this.ownAnswers,
    required this.roundPoints,
    required this.votesToReject,
  });

  factory NpatView({
    required int roundNumber,
    required int totalRounds,
    required String letter,
    required _ito06c12.NpatPhase phase,
    required List<_imd4x63v.NpatAnswerView> answers,
    required List<String> donePlayerIds,
    _iimw8cqz.NpatAnswers? ownAnswers,
    required Map<String, int> roundPoints,
    required int votesToReject,
  }) = _NpatViewImpl;

  factory NpatView.fromJson(Map<String, dynamic> jsonSerialization) {
    return NpatView(
      roundNumber: jsonSerialization['roundNumber'] as int,
      totalRounds: jsonSerialization['totalRounds'] as int,
      letter: jsonSerialization['letter'] as String,
      phase: _ito06c12.NpatPhase.fromJson(
        (jsonSerialization['phase'] as String),
      ),
      answers: _i7ldh2n2.Protocol().deserialize<List<_imd4x63v.NpatAnswerView>>(
        jsonSerialization['answers'],
      ),
      donePlayerIds: _i7ldh2n2.Protocol().deserialize<List<String>>(
        jsonSerialization['donePlayerIds'],
      ),
      ownAnswers: jsonSerialization['ownAnswers'] == null
          ? null
          : _i7ldh2n2.Protocol().deserialize<_iimw8cqz.NpatAnswers>(
              jsonSerialization['ownAnswers'],
            ),
      roundPoints: _i7ldh2n2.Protocol().deserialize<Map<String, int>>(
        jsonSerialization['roundPoints'],
      ),
      votesToReject: jsonSerialization['votesToReject'] as int,
    );
  }

  int roundNumber;

  int totalRounds;

  /// The letter every answer this round must start with.
  String letter;

  _ito06c12.NpatPhase phase;

  /// Every answer on the board in review and results; empty in answering.
  List<_imd4x63v.NpatAnswerView> answers;

  /// Players who finished the current phase: submitted their answers while
  /// answering, or finished voting while reviewing.
  List<String> donePlayerIds;

  /// The reader's submitted answers while answering, if any.
  _iimw8cqz.NpatAnswers? ownAnswers;

  /// Points each player earned this round; empty until results.
  Map<String, int> roundPoints;

  /// How many votes to remove it takes to reject an answer.
  int votesToReject;

  /// Returns a shallow copy of this [NpatView]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  NpatView copyWith({
    int? roundNumber,
    int? totalRounds,
    String? letter,
    _ito06c12.NpatPhase? phase,
    List<_imd4x63v.NpatAnswerView>? answers,
    List<String>? donePlayerIds,
    _iimw8cqz.NpatAnswers? ownAnswers = const _UndefinedNpatView$ownAnswers(),
    Map<String, int>? roundPoints,
    int? votesToReject,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NpatView',
      'roundNumber': roundNumber,
      'totalRounds': totalRounds,
      'letter': letter,
      'phase': phase.toJson(),
      'answers': answers.toJson(valueToJson: (v) => v.toJson()),
      'donePlayerIds': donePlayerIds.toJson(),
      if (ownAnswers != null) 'ownAnswers': ownAnswers?.toJson(),
      'roundPoints': roundPoints.toJson(),
      'votesToReject': votesToReject,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NpatView',
      'roundNumber': roundNumber,
      'totalRounds': totalRounds,
      'letter': letter,
      'phase': phase.toJson(),
      'answers': answers.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'donePlayerIds': donePlayerIds.toJson(),
      if (ownAnswers != null) 'ownAnswers': ownAnswers?.toJsonForProtocol(),
      'roundPoints': roundPoints.toJson(),
      'votesToReject': votesToReject,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _NpatViewImpl extends NpatView {
  _NpatViewImpl({
    required int roundNumber,
    required int totalRounds,
    required String letter,
    required _ito06c12.NpatPhase phase,
    required List<_imd4x63v.NpatAnswerView> answers,
    required List<String> donePlayerIds,
    _iimw8cqz.NpatAnswers? ownAnswers,
    required Map<String, int> roundPoints,
    required int votesToReject,
  }) : super._(
         roundNumber: roundNumber,
         totalRounds: totalRounds,
         letter: letter,
         phase: phase,
         answers: answers,
         donePlayerIds: donePlayerIds,
         ownAnswers: ownAnswers,
         roundPoints: roundPoints,
         votesToReject: votesToReject,
       );

  /// Returns a shallow copy of this [NpatView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NpatView copyWith({
    int? roundNumber,
    int? totalRounds,
    String? letter,
    _ito06c12.NpatPhase? phase,
    List<_imd4x63v.NpatAnswerView>? answers,
    List<String>? donePlayerIds,
    _iimw8cqz.NpatAnswers? ownAnswers = const _UndefinedNpatView$ownAnswers(),
    Map<String, int>? roundPoints,
    int? votesToReject,
  }) {
    return NpatView(
      roundNumber: roundNumber ?? this.roundNumber,
      totalRounds: totalRounds ?? this.totalRounds,
      letter: letter ?? this.letter,
      phase: phase ?? this.phase,
      answers: answers ?? this.answers.map((e0) => e0.copyWith()).toList(),
      donePlayerIds:
          donePlayerIds ?? this.donePlayerIds.map((e0) => e0).toList(),
      ownAnswers: ownAnswers is _isc.UndefinedSentinel
          ? this.ownAnswers?.copyWith()
          : ownAnswers,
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
      votesToReject: votesToReject ?? this.votesToReject,
    );
  }
}
