import '../../generated/protocol.dart';

/// Everything one I call on (O.G) round keeps between moves.
///
/// The state is stored in `Round.stateJson` through [toJson] and [fromJson],
/// so the game needs no new table. The master of the round is [masterId]
/// — a different player each round — and they pick [letter], and once
/// answers are in they grade every card themselves.
class OgState {
  OgState({
    required this.roundNumber,
    required this.letter,
    required this.usedLetters,
    required this.phase,
    required this.masterId,
    required this.playerIds,
    required this.duplicatePoints,
    required this.answers,
    required this.submitOrder,
    required this.grades,
    required this.roundPoints,
  });

  final int roundNumber;

  /// The letter every answer this round must start with. Null while the
  /// master is still picking.
  final String? letter;

  /// Every letter used so far this game, including [letter].
  final List<String> usedLetters;
  final OgPhase phase;

  /// The player who picks the letter and grades this round; the role
  /// walks the join order and lands on someone else next round.
  final String masterId;

  /// Players taking part in this round, in join order.
  final List<String> playerIds;
  final int duplicatePoints;

  /// Submitted answers by user id. Absent until a player submits.
  final Map<String, NpatAnswers> answers;

  /// Players in the order they first submitted, for the waiting screen and
  /// later awards.
  final List<String> submitOrder;

  /// grades[authorId][category] is the master's decision for that answer.
  /// Absent while the answer is still ungraded.
  final Map<String, Map<NpatCategory, OgGrade>> grades;

  /// Points earned this round, filled once the phase reaches results.
  final Map<String, int> roundPoints;

  OgState copyWith({
    int? roundNumber,
    Object? letter = _unset,
    List<String>? usedLetters,
    OgPhase? phase,
    String? masterId,
    List<String>? playerIds,
    int? duplicatePoints,
    Map<String, NpatAnswers>? answers,
    List<String>? submitOrder,
    Map<String, Map<NpatCategory, OgGrade>>? grades,
    Map<String, int>? roundPoints,
  }) {
    return OgState(
      roundNumber: roundNumber ?? this.roundNumber,
      letter: identical(letter, _unset) ? this.letter : letter as String?,
      usedLetters: usedLetters ?? this.usedLetters,
      phase: phase ?? this.phase,
      masterId: masterId ?? this.masterId,
      playerIds: playerIds ?? this.playerIds,
      duplicatePoints: duplicatePoints ?? this.duplicatePoints,
      answers: answers ?? this.answers,
      submitOrder: submitOrder ?? this.submitOrder,
      grades: grades ?? this.grades,
      roundPoints: roundPoints ?? this.roundPoints,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'roundNumber': roundNumber,
      'letter': letter,
      'usedLetters': usedLetters,
      'phase': phase.toJson(),
      'masterId': masterId,
      'playerIds': playerIds,
      'duplicatePoints': duplicatePoints,
      'answers': {
        for (final entry in answers.entries) entry.key: entry.value.toJson(),
      },
      'submitOrder': submitOrder,
      'grades': {
        for (final author in grades.entries)
          author.key: {
            for (final category in author.value.entries)
              category.key.name: category.value.toJson(),
          },
      },
      'roundPoints': roundPoints,
    };
  }

  static OgState fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['answers'] as Map<String, dynamic>? ?? const {};
    final rawGrades = json['grades'] as Map<String, dynamic>? ?? const {};
    final rawRoundPoints =
        json['roundPoints'] as Map<String, dynamic>? ?? const {};

    return OgState(
      roundNumber: json['roundNumber'] as int,
      letter: json['letter'] as String?,
      usedLetters: (json['usedLetters'] as List<dynamic>).cast<String>(),
      phase: OgPhase.fromJson(json['phase'] as String),
      masterId: json['masterId'] as String,
      playerIds: (json['playerIds'] as List<dynamic>).cast<String>(),
      duplicatePoints: json['duplicatePoints'] as int,
      answers: {
        for (final entry in rawAnswers.entries)
          entry.key: NpatAnswers.fromJson(
            (entry.value as Map).cast<String, dynamic>(),
          ),
      },
      submitOrder: (json['submitOrder'] as List<dynamic>).cast<String>(),
      grades: {
        for (final author in rawGrades.entries)
          author.key: {
            for (final category in (author.value as Map).entries)
              NpatCategory.fromJson(category.key as String): OgGrade.fromJson(
                category.value as String,
              ),
          },
      },
      roundPoints: {
        for (final entry in rawRoundPoints.entries)
          entry.key: entry.value as int,
      },
    );
  }
}

const Object _unset = Object();
