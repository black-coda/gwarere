import '../../generated/protocol.dart';

/// Everything one Name Place Animal Thing round keeps between moves.
///
/// The state is stored in `Round.stateJson` through [toJson] and [fromJson],
/// so a new game needs no new table.
class NpatState {
  NpatState({
    required this.roundNumber,
    required this.letter,
    required this.usedLetters,
    required this.phase,
    required this.playerIds,
    required this.duplicatePoints,
    required this.answers,
    required this.submitOrder,
    required this.votes,
    required this.reviewDone,
    required this.roundPoints,
  });

  final int roundNumber;
  final String letter;

  /// Every letter drawn so far this game, including [letter].
  final List<String> usedLetters;
  final NpatPhase phase;

  /// Players taking part in this round, in join order.
  final List<String> playerIds;
  final int duplicatePoints;

  /// Submitted answers by user id. Absent until a player submits.
  final Map<String, NpatAnswers> answers;

  /// Players in the order they first submitted, for the waiting screen and
  /// later awards.
  final List<String> submitOrder;

  /// votes[voterId][authorId][category] is true when the voter wants that
  /// answer removed.
  final Map<String, Map<String, Map<NpatCategory, bool>>> votes;

  /// Players who marked themselves done voting.
  final Set<String> reviewDone;

  /// Points earned this round, filled once the phase reaches results.
  final Map<String, int> roundPoints;

  NpatState copyWith({
    int? roundNumber,
    String? letter,
    List<String>? usedLetters,
    NpatPhase? phase,
    List<String>? playerIds,
    int? duplicatePoints,
    Map<String, NpatAnswers>? answers,
    List<String>? submitOrder,
    Map<String, Map<String, Map<NpatCategory, bool>>>? votes,
    Set<String>? reviewDone,
    Map<String, int>? roundPoints,
  }) {
    return NpatState(
      roundNumber: roundNumber ?? this.roundNumber,
      letter: letter ?? this.letter,
      usedLetters: usedLetters ?? this.usedLetters,
      phase: phase ?? this.phase,
      playerIds: playerIds ?? this.playerIds,
      duplicatePoints: duplicatePoints ?? this.duplicatePoints,
      answers: answers ?? this.answers,
      submitOrder: submitOrder ?? this.submitOrder,
      votes: votes ?? this.votes,
      reviewDone: reviewDone ?? this.reviewDone,
      roundPoints: roundPoints ?? this.roundPoints,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'roundNumber': roundNumber,
      'letter': letter,
      'usedLetters': usedLetters,
      'phase': phase.toJson(),
      'playerIds': playerIds,
      'duplicatePoints': duplicatePoints,
      'answers': {
        for (final entry in answers.entries) entry.key: entry.value.toJson(),
      },
      'submitOrder': submitOrder,
      'votes': {
        for (final voter in votes.entries)
          voter.key: {
            for (final author in voter.value.entries)
              author.key: {
                for (final category in author.value.entries)
                  category.key.name: category.value,
              },
          },
      },
      'reviewDone': reviewDone.toList(),
      'roundPoints': roundPoints,
    };
  }

  static NpatState fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['answers'] as Map<String, dynamic>? ?? const {};
    final rawVotes = json['votes'] as Map<String, dynamic>? ?? const {};
    final rawReviewDone = json['reviewDone'] as List<dynamic>? ?? const [];
    final rawRoundPoints =
        json['roundPoints'] as Map<String, dynamic>? ?? const {};

    return NpatState(
      roundNumber: json['roundNumber'] as int,
      letter: json['letter'] as String,
      usedLetters: (json['usedLetters'] as List<dynamic>).cast<String>(),
      phase: NpatPhase.fromJson(json['phase'] as String),
      playerIds: (json['playerIds'] as List<dynamic>).cast<String>(),
      duplicatePoints: json['duplicatePoints'] as int,
      answers: {
        for (final entry in rawAnswers.entries)
          entry.key: NpatAnswers.fromJson(
            (entry.value as Map).cast<String, dynamic>(),
          ),
      },
      submitOrder: (json['submitOrder'] as List<dynamic>).cast<String>(),
      votes: {
        for (final voter in rawVotes.entries)
          voter.key: {
            for (final author in (voter.value as Map).entries)
              author.key as String: {
                for (final category in (author.value as Map).entries)
                  NpatCategory.fromJson(category.key as String):
                      category.value as bool,
              },
          },
      },
      reviewDone: rawReviewDone.cast<String>().toSet(),
      roundPoints: {
        for (final entry in rawRoundPoints.entries)
          entry.key: entry.value as int,
      },
    );
  }
}
