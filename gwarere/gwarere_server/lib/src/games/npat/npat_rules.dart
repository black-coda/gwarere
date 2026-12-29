/// Limits and scoring shared by the Name Place Animal Thing rules.
abstract final class NpatRules {
  static const String gameId = 'npat';
  static const int minPlayers = 2;

  /// Letters a round can use, in the order they are drawn from.
  static const String letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  static const int categoriesPerRound = 4;
  static const int maxAnswerLength = 40;

  /// Points for an answer no other player wrote.
  static const int uniquePoints = 10;

  static const int roundsPerGame = 5;
  static const Duration answeringTime = Duration(seconds: 90);
  static const Duration reviewTime = Duration(seconds: 60);
}
