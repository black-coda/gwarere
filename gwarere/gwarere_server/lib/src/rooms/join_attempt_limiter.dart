import '../generated/protocol.dart';
import 'room_rules.dart';

/// Slows down room code guessing. Failed joins are counted per user in a
/// sliding window. Kept in memory because the first release runs one server;
/// a cluster would move this to a shared store.
class JoinAttemptLimiter {
  JoinAttemptLimiter({
    this.maxFailures = RoomRules.maxJoinFailures,
    this.window = RoomRules.joinFailureWindow,
  });

  final int maxFailures;
  final Duration window;

  final Map<String, List<DateTime>> _failures = {};

  /// Throws [RoomException] with [RoomErrorCode.rateLimited] when [userId] has
  /// used up their failed attempts in the current window.
  void ensureAllowed(String userId, {required DateTime now}) {
    if (_recentFailures(userId, now).length >= maxFailures) {
      throw RoomException(
        code: RoomErrorCode.rateLimited,
        message: RoomRules.tooManyTriesMessage,
      );
    }
  }

  void recordFailure(String userId, {required DateTime now}) {
    final failures = _recentFailures(userId, now)..add(now);
    _failures[userId] = failures;
  }

  void recordSuccess(String userId) {
    _failures.remove(userId);
  }

  List<DateTime> _recentFailures(String userId, DateTime now) {
    final failures = _failures[userId];
    if (failures == null) return [];

    final cutoff = now.subtract(window);
    failures.removeWhere((time) => !time.isAfter(cutoff));
    if (failures.isEmpty) {
      _failures.remove(userId);
      return [];
    }
    return failures;
  }
}
