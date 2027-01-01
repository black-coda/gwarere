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

/// One player's view of an I call on (O.G) round. The letter is the
/// master's pick, not a draw, and the grading board is live for everyone
/// so the room can argue as the master decides.
abstract class OgView extends _iv35mfmj.GameView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  OgView._({
    required this.roundNumber,
    required this.totalRounds,
    this.letter,
    required this.phase,
    required this.masterId,
    required this.usedLetters,
    required this.answers,
    required this.donePlayerIds,
    this.ownAnswers,
    required this.roundPoints,
  });

  factory OgView({
    required int roundNumber,
    required int totalRounds,
    String? letter,
    required _i5ygdajp.OgPhase phase,
    required String masterId,
    required List<String> usedLetters,
    required List<_ieglhz6m.OgAnswerView> answers,
    required List<String> donePlayerIds,
    _iimw8cqz.NpatAnswers? ownAnswers,
    required Map<String, int> roundPoints,
  }) = _OgViewImpl;

  factory OgView.fromJson(Map<String, dynamic> jsonSerialization) {
    return OgView(
      roundNumber: jsonSerialization['roundNumber'] as int,
      totalRounds: jsonSerialization['totalRounds'] as int,
      letter: jsonSerialization['letter'] as String?,
      phase: _i5ygdajp.OgPhase.fromJson((jsonSerialization['phase'] as String)),
      masterId: jsonSerialization['masterId'] as String,
      usedLetters: _i7ldh2n2.Protocol().deserialize<List<String>>(
        jsonSerialization['usedLetters'],
      ),
      answers: _i7ldh2n2.Protocol().deserialize<List<_ieglhz6m.OgAnswerView>>(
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
    );
  }

  int roundNumber;

  int totalRounds;

  /// The letter every answer this round must start with; null while the
  /// master is still picking.
  String? letter;

  _i5ygdajp.OgPhase phase;

  /// Who picks the letter and grades this round.
  String masterId;

  /// Letters this game has used, so the picker can grey them out.
  List<String> usedLetters;

  /// Every answer on the board while grading and results; empty before.
  List<_ieglhz6m.OgAnswerView> answers;

  /// Players who locked their answers in. Everyone else's draft locks in
  /// the moment the master submits.
  List<String> donePlayerIds;

  /// The reader's submitted answers while answering, if any.
  _iimw8cqz.NpatAnswers? ownAnswers;

  /// Points each player earned this round; empty until results.
  Map<String, int> roundPoints;

  /// Returns a shallow copy of this [OgView]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  OgView copyWith({
    int? roundNumber,
    int? totalRounds,
    String? letter,
    _i5ygdajp.OgPhase? phase,
    String? masterId,
    List<String>? usedLetters,
    List<_ieglhz6m.OgAnswerView>? answers,
    List<String>? donePlayerIds,
    _iimw8cqz.NpatAnswers? ownAnswers = const _UndefinedNpatView$ownAnswers(),
    Map<String, int>? roundPoints,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'OgView',
      'roundNumber': roundNumber,
      'totalRounds': totalRounds,
      if (letter != null) 'letter': letter,
      'phase': phase.toJson(),
      'masterId': masterId,
      'usedLetters': usedLetters.toJson(),
      'answers': answers.toJson(valueToJson: (v) => v.toJson()),
      'donePlayerIds': donePlayerIds.toJson(),
      if (ownAnswers != null) 'ownAnswers': ownAnswers?.toJson(),
      'roundPoints': roundPoints.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'OgView',
      'roundNumber': roundNumber,
      'totalRounds': totalRounds,
      if (letter != null) 'letter': letter,
      'phase': phase.toJson(),
      'masterId': masterId,
      'usedLetters': usedLetters.toJson(),
      'answers': answers.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'donePlayerIds': donePlayerIds.toJson(),
      if (ownAnswers != null) 'ownAnswers': ownAnswers?.toJsonForProtocol(),
      'roundPoints': roundPoints.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _OgViewImpl extends OgView {
  _OgViewImpl({
    required int roundNumber,
    required int totalRounds,
    String? letter,
    required _i5ygdajp.OgPhase phase,
    required String masterId,
    required List<String> usedLetters,
    required List<_ieglhz6m.OgAnswerView> answers,
    required List<String> donePlayerIds,
    _iimw8cqz.NpatAnswers? ownAnswers,
    required Map<String, int> roundPoints,
  }) : super._(
         roundNumber: roundNumber,
         totalRounds: totalRounds,
         letter: letter,
         phase: phase,
         masterId: masterId,
         usedLetters: usedLetters,
         answers: answers,
         donePlayerIds: donePlayerIds,
         ownAnswers: ownAnswers,
         roundPoints: roundPoints,
       );

  /// Returns a shallow copy of this [OgView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  OgView copyWith({
    int? roundNumber,
    int? totalRounds,
    Object? letter = _Undefined,
    _i5ygdajp.OgPhase? phase,
    String? masterId,
    List<String>? usedLetters,
    List<_ieglhz6m.OgAnswerView>? answers,
    List<String>? donePlayerIds,
    _iimw8cqz.NpatAnswers? ownAnswers = const _UndefinedNpatView$ownAnswers(),
    Map<String, int>? roundPoints,
  }) {
    return OgView(
      roundNumber: roundNumber ?? this.roundNumber,
      totalRounds: totalRounds ?? this.totalRounds,
      letter: letter is String? ? letter : this.letter,
      phase: phase ?? this.phase,
      masterId: masterId ?? this.masterId,
      usedLetters: usedLetters ?? this.usedLetters.map((e0) => e0).toList(),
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
    );
  }
}
