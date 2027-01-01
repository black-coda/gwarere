import 'package:gwarere_client/gwarere_client.dart';

/// Room calls the app needs from the server. An interface so the room bloc
/// can be tested without a server.
abstract interface class RoomRepository {
  Future<CreatedRoom> createRoom({
    required String name,
    required String gameId,
    required int duplicatePoints,
    required String character,
  });

  Future<int> joinRoom({
    required String code,
    required String name,
    required String character,
  });

  Stream<RoomView> watchRoom(int roomId);

  Future<void> leaveRoom(int roomId);

  /// Host starts round one of the room's game.
  Future<void> startGame(int roomId);

  /// Sends one move in the current round.
  Future<void> act(int roomId, PlayerAction action);

  /// Host moves from results to the next round.
  Future<void> nextRound(int roomId);

  /// Host ends the game early, with the scores so far.
  Future<void> endGame(int roomId);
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
  static const String startFailed =
      'Could not start the game. Check your connection and try again.';
  static const String actionFailed =
      'Could not send that move. Check your connection and try again.';
  static const String nextRoundFailed =
      'Could not start the next round. Check your connection and try again.';
  static const String endGameFailed =
      'Could not end the game. Check your connection and try again.';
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
    required String character,
  }) async {
    try {
      return await _client.room.createRoom(
        name,
        gameId,
        duplicatePoints,
        character,
      );
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable();
    }
  }

  @override
  Future<int> joinRoom({
    required String code,
    required String name,
    required String character,
  }) async {
    try {
      return await _client.room.joinRoom(code, name, character);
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

  @override
  Future<void> startGame(int roomId) async {
    try {
      await _client.room.startGame(roomId);
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable(RoomMessages.startFailed);
    }
  }

  @override
  Future<void> act(int roomId, PlayerAction action) async {
    try {
      await _client.room.act(roomId, action);
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable(RoomMessages.actionFailed);
    }
  }

  @override
  Future<void> nextRound(int roomId) async {
    try {
      await _client.room.nextRound(roomId);
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable(RoomMessages.nextRoundFailed);
    }
  }

  @override
  Future<void> endGame(int roomId) async {
    try {
      await _client.room.endGame(roomId);
    } on RoomException catch (error) {
      throw RoomRejected(error.message, code: error.code);
    } catch (_) {
      throw const RoomUnavailable(RoomMessages.endGameFailed);
    }
  }
}
