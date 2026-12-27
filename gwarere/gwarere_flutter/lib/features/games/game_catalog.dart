/// A game the app can offer, as the Games screen lists it.
class GameEntry {
  const GameEntry({
    required this.id,
    required this.name,
    required this.playersLabel,
    this.sticker = 'pencil',
  });

  /// The id the server knows the game by, such as `npat`.
  final String id;
  final String name;
  final String playersLabel;

  /// The wobbo sticker drawn on the card.
  final String sticker;
}

/// The games we have today.
///
/// The server owns which games a room can run; until there is an endpoint for
/// that, the client lists the same games by hand. `HomeScreen.gameId` must
/// stay one of these.
const gameCatalog = [
  GameEntry(
    id: 'npat',
    name: 'Name Place Animal Thing',
    playersLabel: '2 or more players',
    sticker: 'pencil',
  ),
];
