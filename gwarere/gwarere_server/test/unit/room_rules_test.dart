import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:gwarere_server/src/rooms/join_attempt_limiter.dart';
import 'package:gwarere_server/src/rooms/room_rules.dart';
import 'package:test/test.dart';

void main() {
  group('RoomRules', () {
    test('normalizes a typed room code', () {
      expect(RoomRules.normalizeCode('  ab cd '), 'ABCD');
      expect(RoomRules.isWellFormedCode('ABCD'), isTrue);
      expect(RoomRules.isWellFormedCode('AB1D'), isFalse);
      expect(RoomRules.isWellFormedCode('ABC'), isFalse);
      expect(RoomRules.isWellFormedCode('ABID'), isFalse);
    });

    test('trims and collapses spaces in a name', () {
      expect(RoomRules.validateName('  Ada   Lovelace '), 'Ada Lovelace');
    });

    test('accepts a name with Yoruba and Igbo marks', () {
      expect(RoomRules.validateName('Adéọlá Ọ̀ṣun'), 'Adéọlá Ọ̀ṣun');
    });

    test('rejects an empty name', () {
      expect(
        () => RoomRules.validateName('   '),
        throwsA(
          isA<RoomException>()
              .having((e) => e.code, 'code', RoomErrorCode.invalidInput)
              .having((e) => e.message, 'message', 'Pick a name.'),
        ),
      );
    });

    test('rejects a name longer than 20 characters', () {
      expect(
        () => RoomRules.validateName('a' * 21),
        throwsA(
          isA<RoomException>()
              .having((e) => e.code, 'code', RoomErrorCode.invalidInput)
              .having(
                (e) => e.message,
                'message',
                'Use 20 characters or fewer for your name.',
              ),
        ),
      );
    });

    test('accepts only the three duplicate point values', () {
      for (final value in [5, 0, -5]) {
        expect(RoomRules.validateDuplicatePoints(value), value);
      }
      expect(
        () => RoomRules.validateDuplicatePoints(3),
        throwsA(
          isA<RoomException>().having(
            (e) => e.code,
            'code',
            RoomErrorCode.invalidInput,
          ),
        ),
      );
    });

    test('accepts a simple game id and rejects bad ones', () {
      expect(RoomRules.validateGameId(' NPAT '), 'npat');
      expect(
        () => RoomRules.validateGameId('not a game!'),
        throwsA(isA<RoomException>()),
      );
    });
  });

  group('JoinAttemptLimiter', () {
    final start = DateTime.utc(2026, 12, 26, 21);

    test('blocks a user after ten failures in the window', () {
      final limiter = JoinAttemptLimiter();

      for (var i = 0; i < RoomRules.maxJoinFailures; i++) {
        limiter.ensureAllowed('user-1', now: start);
        limiter.recordFailure('user-1', now: start);
      }

      expect(
        () => limiter.ensureAllowed(
          'user-1',
          now: start.add(const Duration(seconds: 30)),
        ),
        throwsA(
          isA<RoomException>()
              .having((e) => e.code, 'code', RoomErrorCode.rateLimited)
              .having(
                (e) => e.message,
                'message',
                RoomRules.tooManyTriesMessage,
              ),
        ),
      );
      // Another user is not affected.
      limiter.ensureAllowed('user-2', now: start);
    });

    test('allows tries again after the window has passed', () {
      final limiter = JoinAttemptLimiter();

      for (var i = 0; i < RoomRules.maxJoinFailures; i++) {
        limiter.recordFailure('user-1', now: start);
      }

      limiter.ensureAllowed(
        'user-1',
        now: start.add(RoomRules.joinFailureWindow),
      );
    });

    test('a successful join clears earlier failures', () {
      final limiter = JoinAttemptLimiter();

      for (var i = 0; i < RoomRules.maxJoinFailures; i++) {
        limiter.recordFailure('user-1', now: start);
      }
      limiter.recordSuccess('user-1');
      limiter.ensureAllowed('user-1', now: start);
    });
  });
}
