/// A game the app can offer, as the Games screen lists it.
library;

import '../og/og_text.dart';
import '../xo/xo_text.dart';

class GameEntry {
  const GameEntry({
    required this.id,
    required this.name,
    required this.minPlayers,
    required this.rule,
    required this.about,
    required this.howToPlay,
    required this.scoring,
    this.scoringNote,
    this.rounds,
    this.roundsNoun = 'rounds',
    this.timePerRound,
    this.maxPlayers,
    this.sticker = 'pencil',
    this.duplicatePoints = 5,
  });

  /// The id the server knows the game by, such as `npat`.
  final String id;
  final String name;

  /// The fewest players a room of this game needs. Both the card's label
  /// and the short chip under the title come from it.
  final int minPlayers;

  /// The most players the game takes, when the room size is fixed. Null
  /// means the game grows with the room.
  final int? maxPlayers;

  /// '2 or more players' — what the cards say. A fixed-size game says
  /// '2 players' instead.
  String get playersLabel => maxPlayers == null
      ? '$minPlayers or more players'
      : maxPlayers == minPlayers
      ? '$minPlayers players'
      : '$minPlayers–$maxPlayers players';

  /// '2+ players' — the short chip on the game's own screen.
  String get playersShortLabel => maxPlayers == null
      ? '$minPlayers+ players'
      : maxPlayers == minPlayers
      ? '$minPlayers players'
      : '$minPlayers–$maxPlayers players';

  /// How long one answering round lasts, when the game is timed. Null
  /// hides the time chip on the game's own screen.
  final Duration? timePerRound;

  /// How many rounds make a full game, when the game counts rounds. Null
  /// hides the rounds chip.
  final int? rounds;

  /// What the game calls one of [rounds]: 'rounds' for most games,
  /// 'matches' for X and O.
  final String roundsNoun;

  /// The one-line rule on the back of the card in the Home deck.
  final String rule;

  /// A short line saying what the game is, shown under the title on
  /// the game's own screen.
  final String about;

  /// How the game goes, one step per line, in play order.
  final List<String> howToPlay;

  /// What each kind of answer is worth, as `what` and `points` pairs.
  final List<({String what, String points})> scoring;

  /// A rule worth spelling out under the points, such as what a tied vote
  /// does. Null shows no note.
  final String? scoringNote;

  /// The wobbo sticker drawn on the card.
  final String sticker;

  /// What a shared answer is worth in a room of this game, as the server
  /// accepts it: 5, 0 or -5.
  final int duplicatePoints;
}

/// The games we have today.
///
/// The server owns which games a room can run; until there is an endpoint for
/// that, the client lists the same games by hand. `HomeScreen.gameId` must
/// stay one of these.
const gameCatalog = [
  GameEntry(
    id: 'npat',
    name: 'I Call On (Auto Mode)',
    minPlayers: npatMinPlayers,
    rounds: npatRounds,
    timePerRound: npatAnswerTime,
    rule: 'Fill in all four before the timer runs out.',
    about: 'One letter, four answers. Rare answers win more.',
    howToPlay: [
      'Everyone gets the same letter to start.',
      'You have $npatAnswerSeconds seconds to write a Name, a Place, an '
          'Animal and a Thing that start with it.',
      'Vote to keep or vote out each answer — you can change your vote '
          'until the round ends.',
      'Answers that stay earn points, and the ones nobody else wrote earn '
          'more.',
      'After $npatRounds rounds, the player with the highest score wins.',
    ],
    scoring: [
      (what: 'An answer nobody else wrote', points: '$npatUniquePoints'),
      (
        what: 'An answer someone else also wrote',
        points: '$npatDuplicatePoints',
      ),
      (what: 'Left blank, or voted out by the group', points: '0'),
    ],
    scoringNote: 'A tied vote leaves the answer in.',
    sticker: 'pencil',
    duplicatePoints: npatDuplicatePoints,
  ),
  GameEntry(
    id: 'og',
    name: 'I Call On (O.G)',
    minPlayers: ogMinPlayers,
    rounds: ogRounds,
    rule: 'Each round a new master picks the letter and grades the answers.',
    about:
        'One player masters each round: they pick the letter, everyone '
        'writes, they grade every card in the open — and next round the '
        'role moves on to someone else.',
    howToPlay: [
      'Each round one player is the master, and they pick a letter the '
          'game has not used yet.',
      'Everyone writes a Name, a Place, an Animal and a Thing that start '
          'with that letter.',
      'When the master sends their answers, every draft still on the table '
          'locks in.',
      'The master keeps or rejects each card in the open, then scores the '
          'round.',
      'The role then passes to the next player in the room, so everyone '
          'takes a turn at the letter; after $ogRounds letters, the '
          'highest score wins.',
    ],
    scoring: [
      (what: 'An answer nobody else wrote', points: '$ogUniquePoints'),
      (
        what: 'An answer someone else also wrote',
        points: '$ogDuplicatePoints',
      ),
      (what: 'Left blank, or rejected by the master', points: '0'),
    ],
    scoringNote:
        'The master grades their own card too, and only the master '
        'can reject.',
    sticker: 'quiz',
    duplicatePoints: ogDuplicatePoints,
  ),
  GameEntry(
    id: 'xo',
    name: 'X and O',
    minPlayers: xoMinPlayers,
    maxPlayers: xoMaxPlayers,
    rounds: xoRounds,
    roundsNoun: 'matches',
    timePerRound: xoMoveTime,
    rule:
        'Three in a row takes the match; the best of five takes the '
        'game.',
    about:
        'Two players, one board: X and O take turns, three marks in a row '
        'wins the match, and the game is the best of five.',
    howToPlay: [
      'X moves first, and from then on you take turns claiming an empty '
          'square.',
      'Three of your marks in a row — across, down or diagonal — wins '
          'the match.',
      'Each move has $xoMoveSeconds seconds; run out of time and you '
          'forfeit the match.',
      'A drawn match pays both players $xoDrawPoints points.',
      'After $xoRounds matches the scores are added up, and the highest '
          'score wins.',
    ],
    scoring: [
      (what: 'Winning a match', points: '$xoWinPoints'),
      (what: 'Drawing a match', points: '$xoDrawPoints'),
      (what: 'Losing a match', points: '$xoLossPoints'),
    ],
    sticker: 'puzzle',
  ),
];

/// What a shared answer pays in a room of NPAT, and what the app asks the
/// server for when it creates one.
const npatDuplicatePoints = 5;

/// The rules the server runs NPAT by (`NpatRules` in `npat_rules.dart`),
/// mirrored here so the screen can explain them before anyone joins.
const npatUniquePoints = 10;
const npatMinPlayers = 2;
const npatRounds = 5;
const npatAnswerSeconds = 90;
const npatAnswerTime = Duration(seconds: npatAnswerSeconds);
