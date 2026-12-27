import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the character a player picked, keyed by user id, so their sticker
/// follows them on this phone.
abstract interface class PlayerCharacterStore {
  Future<String?> read(String userId);

  Future<void> write(String userId, String character);
}

class SharedPreferencesPlayerCharacterStore implements PlayerCharacterStore {
  SharedPreferencesPlayerCharacterStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  String _key(String userId) => 'player_character_$userId';

  @override
  Future<String?> read(String userId) => _preferences.getString(_key(userId));

  @override
  Future<void> write(String userId, String character) =>
      _preferences.setString(_key(userId), character);
}
