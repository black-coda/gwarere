import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'room_service.dart';

/// Room endpoints. Every method requires sign-in and takes the player from
/// the session, never from a parameter.
class RoomEndpoint extends Endpoint {
  RoomEndpoint({RoomService? rooms}) : _rooms = rooms ?? RoomService();

  final RoomService _rooms;

  @override
  bool get requireLogin => true;

  Future<CreatedRoom> createRoom(
    Session session,
    String name,
    String gameId,
    int duplicatePoints,
    String character,
  ) {
    return _rooms.createRoom(
      session,
      userId: _userId(session),
      name: name,
      character: character,
      gameId: gameId,
      duplicatePoints: duplicatePoints,
    );
  }

  Future<int> joinRoom(
    Session session,
    String code,
    String name,
    String character,
  ) {
    return _rooms.joinRoom(
      session,
      userId: _userId(session),
      code: code,
      name: name,
      character: character,
    );
  }

  Stream<RoomView> watchRoom(Session session, int roomId) {
    return _rooms.watchRoom(
      session,
      userId: _userId(session),
      roomId: roomId,
    );
  }

  Future<void> leaveRoom(Session session, int roomId) {
    return _rooms.leaveRoom(
      session,
      userId: _userId(session),
      roomId: roomId,
    );
  }

  Future<void> startGame(Session session, int roomId) {
    return _rooms.startGame(
      session,
      userId: _userId(session),
      roomId: roomId,
    );
  }

  Future<void> act(Session session, int roomId, PlayerAction action) {
    return _rooms.act(
      session,
      userId: _userId(session),
      roomId: roomId,
      action: action,
    );
  }

  Future<void> nextRound(Session session, int roomId) {
    return _rooms.nextRound(
      session,
      userId: _userId(session),
      roomId: roomId,
    );
  }

  Future<void> endGame(Session session, int roomId) {
    return _rooms.endGame(
      session,
      userId: _userId(session),
      roomId: roomId,
    );
  }

  String _userId(Session session) => session.authenticated!.userIdentifier;
}
