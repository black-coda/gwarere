import 'dart:math';

import '../generated/protocol.dart';

/// What an engine needs to start or reset a round. The service fills it in
/// from the room and a server-side random source, so tests can pass fixed
/// values.
class GameContext {
  const GameContext({
    required this.playerIds,
    required this.duplicatePoints,
    required this.random,
  });

  /// User ids of the players taking part, in the order they joined.
  final List<String> playerIds;

  /// Points a shared answer is worth (5, 0 or -5).
  final int duplicatePoints;

  /// The only source of randomness engines use.
  final Random random;
}

/// A move the rules do not allow, with words the player can read.
class GameRuleException implements Exception {
  const GameRuleException(this.message);

  final String message;

  @override
  String toString() => 'GameRuleException: $message';
}

/// An online game's rules, as pure functions: state in, new state out.
///
/// Engines never touch the database, sessions or the clock. The service
/// stores the encoded state in the round, sets deadlines from [phaseDuration]
/// and calls [onTimeout] when they run out.
abstract interface class GameEngine<S extends Object> {
  String get id;

  /// Fewest players needed to start.
  int get minPlayers;

  /// Whether every move restarts the phase deadline, so [phaseDuration]
  /// reads as an inactivity grace instead of a countdown a busy player
  /// could run out of. When false, the deadline is set when the phase
  /// begins and moves only when the phase changes.
  bool get restartsDeadlineOnAction;

  S start(GameContext context);

  /// Starts the next round after a finished one, keeping what the game needs
  /// from [state] (such as the letters already used).
  S nextRound(S state, GameContext context);

  /// Applies [action] for [playerId] or throws a [GameRuleException].
  S apply(S state, String playerId, PlayerAction action);

  /// Closes whatever phase the timer ran out on.
  S onTimeout(S state);

  /// Adjusts the state when [playerId] leaves the room mid-game so a role
  /// they held — the round's master, for example — passes to someone else
  /// instead of leaving the round stuck. Returns [state] unchanged when
  /// there is nothing to hand over.
  S onPlayerLeft(S state, String playerId);

  /// The part of [state] [playerId] may see. Never leaks another player's
  /// secrets.
  GameView viewFor(S state, String playerId);

  Map<String, dynamic> encode(S state);

  S decode(Map<String, dynamic> json);

  /// Name of the current phase, shown in `RoomView.phase`.
  String phaseOf(S state);

  int roundNumberOf(S state);

  /// How long a phase lasts from the moment it begins, or null when the phase
  /// waits for players (for example, the results screen).
  Duration? phaseDuration(S state);

  /// Points each player earned in the round once it is scored; empty before
  /// the game reaches its results phase.
  Map<String, int> roundPoints(S state);

  /// Whether the game is over once the current results are shown.
  bool isGameOver(S state);
}
