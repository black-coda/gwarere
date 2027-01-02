/// Limits and scoring shared by the X and O rules.
abstract final class XoRules {
  static const String gameId = 'xo';
  static const int minPlayers = 2;
  static const int maxPlayers = 2;

  /// Matches one game is played over; the best of five decides it.
  static const int roundsPerGame = 5;

  /// Points for winning a match.
  static const int winPoints = 10;

  /// Points both players take for a drawn match.
  static const int drawPoints = 5;

  /// Points for the player who lost a match.
  static const int lossPoints = 0;

  /// Squares on the board.
  static const int cells = 9;

  /// How long the player to move has before the match is forfeited to
  /// their opponent. Every move restarts it, so it reads as a turn timer.
  static const Duration moveTime = Duration(seconds: 30);
}
