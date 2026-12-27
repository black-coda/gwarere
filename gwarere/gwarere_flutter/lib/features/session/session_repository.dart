import 'package:gwarere_client/gwarere_client.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// The session calls the app needs from the Serverpod client. An interface so
/// blocs and cubits can be tested without a server.
abstract interface class SessionRepository {
  /// Restores the session kept on the phone. Returns the user id, or null if
  /// no session is stored.
  Future<String?> restore();

  /// Creates an anonymous account, stores its session on the phone and returns
  /// the user id.
  Future<String> signInAnonymously();
}

class ClientSessionRepository implements SessionRepository {
  const ClientSessionRepository(this._client);

  final Client _client;

  @override
  Future<String?> restore() async {
    await _client.auth.initialize();
    return _client.auth.authInfo?.authUserId.toString();
  }

  @override
  Future<String> signInAnonymously() async {
    final auth = await _client.anonymousIdp.login();
    await _client.auth.updateSignedInUser(auth);
    return auth.authUserId.toString();
  }
}
