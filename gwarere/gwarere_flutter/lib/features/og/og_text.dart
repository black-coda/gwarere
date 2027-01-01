/// Client copies of the I call on (O.G) rules the server runs by
/// (`OgRules` in `og_rules.dart`), mirrored here so the screens can
/// explain the game before anyone plays it.
library;

/// The alphabet one game plays through: one letter per round, in order,
/// until the letters run out.
const String ogLetters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

/// Points for an answer no other player wrote.
const int ogUniquePoints = 10;

/// The fewest players a room of O.G needs.
const int ogMinPlayers = 2;

/// How many rounds make a full game — one per letter.
const int ogRounds = 26;

/// What a shared answer pays in a room of O.G, as the server accepts it:
/// 5, 0 or -5.
const int ogDuplicatePoints = 5;

/// How long the room waits for an absent master to pick a letter or finish
/// grading before deciding for them.
const int ogGraceSeconds = 90;
