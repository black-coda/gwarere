import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether a player has already seen the lobby tour.
abstract interface class LobbyTourStore {
  Future<bool> seen(String userId);

  Future<void> markSeen(String userId);
}

class SharedPreferencesLobbyTourStore implements LobbyTourStore {
  SharedPreferencesLobbyTourStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  String _key(String userId) => 'lobby_tour_seen_$userId';

  @override
  Future<bool> seen(String userId) async =>
      await _preferences.getBool(_key(userId)) ?? false;

  @override
  Future<void> markSeen(String userId) =>
      _preferences.setBool(_key(userId), true);
}
