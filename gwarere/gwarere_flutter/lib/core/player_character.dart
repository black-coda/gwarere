/// The wobbo characters a player may pick as their own, in the order shown in
/// the picker. Keep this list in step with the wobbo guide (11 characters).
const playerCharacters = [
  'tomiwa',
  'ada',
  'kofi',
  'leila',
  'zoe',
  'marcus',
  'baba',
  'imani',
  'andre',
  'simone',
  'idris',
];

/// Picks the character that belongs to a player who has not chosen one yet.
/// The same player keeps the same fallback character on every screen.
String defaultCharacterFor(String userId) {
  var hash = 0;
  for (final unit in userId.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return playerCharacters[hash % playerCharacters.length];
}

/// True when [character] is one of the characters a player can pick.
bool isPlayerCharacter(String character) =>
    playerCharacters.contains(character);

/// How a character's name is written for people: "tomiwa" -> "Tomiwa".
String playerCharacterLabel(String character) {
  if (character.isEmpty) return character;
  return '${character[0].toUpperCase()}${character.substring(1)}';
}
