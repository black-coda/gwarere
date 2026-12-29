import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'room_service.dart';

/// Runs when a round phase's timer runs out and asks the room service to
/// close the phase, if that phase is still open.
class RoundDeadlineFutureCall extends FutureCall {
  Future<void> handle(Session session, RoundDeadline deadline) async {
    await RoomService().handleDeadline(session, deadline);
  }
}
