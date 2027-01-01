/// Limits and scoring shared by the I call on (O.G) rules.
///
/// O.G is the variant of Auto Mode where each round one player is the
/// master of that round: they pick the letter instead of the server
/// drawing one, they grade every answer instead of the group voting, and
/// the master's submit is the clock. The role is never held for long — it
/// moves to the next player each round until the alphabet runs out.
abstract final class OgRules {
  static const String gameId = 'og';

  static const int minPlayers = 2;

  /// Letters a game may use, one round each, in order.
  static const String letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  /// One round per letter: the whole alphabet exhausts the game.
  static const int roundsPerGame = 26;

  static const int categoriesPerRound = 4;
  static const int maxAnswerLength = 40;

  /// Points for an answer no other player wrote.
  static const int uniquePoints = 10;

  /// How long the room waits for an absent master to pick a letter or
  /// finish grading before deciding for them, so a disconnect cannot
  /// freeze the round.
  static const Duration graceTime = Duration(seconds: 90);
}
