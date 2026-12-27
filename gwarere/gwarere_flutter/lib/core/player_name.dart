/// Rules for a player's display name. The server checks the same rules; the
/// app checks them first so a typo is caught before a network call.
abstract final class PlayerName {
  static const int maxLength = 20;

  /// Trims the ends and turns runs of whitespace into one space. Marks such as
  /// ẹ, ọ and ṣ are kept as they are.
  static String normalize(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Returns a plain message when [raw] cannot be used, or null when it can.
  static String? validate(String raw) {
    final name = normalize(raw);
    if (name.isEmpty) return 'Pick a name.';
    if (name.runes.length > maxLength) {
      return 'Use $maxLength characters or fewer for your name.';
    }
    return null;
  }
}
