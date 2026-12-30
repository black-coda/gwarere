import '../generated/protocol.dart';

/// Limits and wording shared by every room action.
abstract final class RoomRules {
  static const int codeLength = 4;

  /// No I or O, so nobody misreads a code.
  static const String codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const int maxCodeAttempts = 12;

  static const int maxNameLength = 20;
  static const int maxGameIdLength = 32;
  static const int maxJoinFailures = 10;
  static const Duration joinFailureWindow = Duration(minutes: 1);
  static const Set<int> duplicatePointValues = {5, 0, -5};
  static const Set<String> playerCharacters = {
    'tomiwa',
    'ada',
    'kofi',
    'leila',
    'zoe',
    'marcus',
    'baba',
    'imani',
    'andre',
    'simone',
    'idris',
  };

  static const String gameUnavailableMessage = 'That game is not available.';
  static const String unknownRoomMessage =
      'No room has this code. Check it and try again.';
  static const String tooManyTriesMessage =
      'Too many tries. Wait a minute and try again.';
  static const String roomGoneMessage = 'This room no longer exists.';
  static const String notMemberMessage = 'You are not in this room.';
  static const String alreadyStartedMessage =
      'This game has already started. Ask for a new room code.';

  static String channelFor(int roomId) => 'room_$roomId';

  static String normalizeCode(String raw) =>
      raw.replaceAll(RegExp(r'\s+'), '').toUpperCase();

  static bool isWellFormedCode(String code) {
    if (code.length != codeLength) return false;
    for (final rune in code.runes) {
      if (!codeAlphabet.contains(String.fromCharCode(rune))) return false;
    }
    return true;
  }

  static String normalizeName(String raw) =>
      // removes extra whitespace and trims the name to avoid accidental spaces at the start or end
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Returns the cleaned name or throws a [RoomException].
  static String validateName(String raw) {
    final name = normalizeName(raw);
    if (name.isEmpty) {
      throw RoomException(
        code: RoomErrorCode.invalidInput,
        message: 'Pick a name.',
      );
    }
    if (name.runes.length > maxNameLength) {
      throw RoomException(
        code: RoomErrorCode.invalidInput,
        message: 'Use $maxNameLength characters or fewer for your name.',
      );
    }
    return name;
  }

  /// Returns the cleaned game id or throws a [RoomException].
  static String validateGameId(String raw) {
    final id = raw.trim().toLowerCase();
    if (id.isEmpty) {
      throw RoomException(
        code: RoomErrorCode.invalidInput,
        message: 'Pick a game to play.',
      );
    }
    final isValid =
        id.length <= maxGameIdLength && RegExp(r'^[a-z0-9_-]+$').hasMatch(id);
    if (!isValid) {
      throw RoomException(
        code: RoomErrorCode.invalidInput,
        message: gameUnavailableMessage,
      );
    }
    return id;
  }

  static String validateCharacter(String raw) {
    final character = raw.trim().toLowerCase();
    if (!playerCharacters.contains(character)) {
      throw RoomException(
        code: RoomErrorCode.invalidInput,
        message: 'Pick a character.',
      );
    }
    return character;
  }

  static int validateDuplicatePoints(int value) {
    if (!duplicatePointValues.contains(value)) {
      throw RoomException(
        code: RoomErrorCode.invalidInput,
        message: 'Duplicate answers must be worth 5, 0 or -5 points.',
      );
    }
    return value;
  }
}
