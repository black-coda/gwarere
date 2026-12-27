import 'package:shared_preferences/shared_preferences.dart';

/// Keeps each player's display name on the phone, keyed by user id, so the
/// name follows the session but never leaves the device.
abstract interface class PlayerNameStore {
  Future<String?> read(String userId);

  Future<void> write(String userId, String name);
}

class SharedPreferencesPlayerNameStore implements PlayerNameStore {
  SharedPreferencesPlayerNameStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  String _key(String userId) => 'player_name_$userId';

  @override
  Future<String?> read(String userId) => _preferences.getString(_key(userId));

  @override
  Future<void> write(String userId, String name) =>
      _preferences.setString(_key(userId), name);
}
