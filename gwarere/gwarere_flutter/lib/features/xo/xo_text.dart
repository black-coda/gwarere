/// Client copies of the X and O rules the server runs by (`XoRules` in
/// `xo_rules.dart`), mirrored here so the screens can explain the game
/// before anyone plays it.
library;

/// The fewest players a room of X and O needs — and the most it takes:
/// the game is exactly two players.
const int xoMinPlayers = 2;
const int xoMaxPlayers = 2;

/// Matches one game is played over; the best of five decides it.
const int xoRounds = 5;

/// Seconds the player to move has before the match is forfeited. Every
/// move restarts it.
const int xoMoveSeconds = 30;
const Duration xoMoveTime = Duration(seconds: xoMoveSeconds);

/// Points for winning, drawing and losing a match.
const int xoWinPoints = 10;
const int xoDrawPoints = 5;
const int xoLossPoints = 0;

/// The seconds left at which the board starts warning that the clock is
/// running down. Above it there is no countdown on screen at all.
const int xoUrgentSeconds = 10;
