import 'package:gwarere_client/gwarere_client.dart';

/// Room calls the app needs from the server. An interface so the room bloc
/// can be tested without a server.
abstract interface class RoomRepository {
  Future<CreatedRoom> createRoom({
    required String name,
    required String gameId,
    required int duplicatePoints,
  });

  Future<int> joinRoom({required String code, required String name});

  Stream<RoomView> watchRoom(int roomId);

  Future<void> leaveRoom(int roomId);
}

/// A room call that failed in a way the player should hear about.
sealed class RoomFailure implements Exception {
  const RoomFailure(this.message);

  /// Plain words the app can show as they are.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The server refused the action and explained why (wrong code, full room
/// already started, too many tries, bad name).
final class RoomRejected extends RoomFailure {
  const RoomRejected(super.message, {this.code});

  final RoomErrorCode? code;
}

/// The server could not be reached or gave no usable answer. Trying again
/// may work.
final class RoomUnavailable extends RoomFailure {
  const RoomUnavailable([super.message = RoomMessages.unreachable]);
}

abstract final class RoomMessages {
  static const String unreachable =
      'Could not reach the server. Check your connection and try again.';
  static const String leaveFailed =
      'Could not leave the room. Check your connection and try again.';
  static const String unexpected = 'Something went wrong. Try again.';
}

class ClientRoomRepository implements RoomRepository {
  const ClientRoomRepository(this._client);

  final Client _client;

  @override
  Future<CreatedRoom> createRoom({
    required String name,
    required String gameId,
    required int duplicatePoints,
  }) async {
    try {
      return await _client.room.createRoom(name, gameId, duplicatePoints);
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable();
    }
  }

  @override
  Future<int> joinRoom({required String code, required String name}) async {
    try {
      return await _client.room.joinRoom(code, name);
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable();
    }
  }

  @override
  Stream<RoomView> watchRoom(int roomId) async* {
    try {
      await for (final view in _client.room.watchRoom(roomId)) {
        yield view;
      }
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable();
    }
  }

  @override
  Future<void> leaveRoom(int roomId) async {
    try {
      await _client.room.leaveRoom(roomId);
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable(RoomMessages.leaveFailed);
    }
  }
}
