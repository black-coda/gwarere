import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// How far a player has got through the first-run flow. Saved after every
/// step, so leaving in the middle is not starting again.
class OnboardingProgress {
  const OnboardingProgress({
    this.step = 0,
    this.answer = '',
    this.character,
    this.done = false,
  });

  /// 0 hello, 1 try it, 2 pick your character, 3 type your name, 4 result.
  final int step;

  /// The answer typed on the "try it" step, kept when going back.
  final String answer;

  /// The character chosen in the picker, or null before picking.
  final String? character;

  /// True once the player picked Create room or Join room on the result card.
  final bool done;

  OnboardingProgress copyWith({
    int? step,
    String? answer,
    String? character,
    bool? done,
  }) {
    return OnboardingProgress(
      step: step ?? this.step,
      answer: answer ?? this.answer,
      character: character ?? this.character,
      done: done ?? this.done,
    );
  }

  Map<String, Object?> toJson() => {
    'step': step,
    'answer': answer,
    'character': character,
    'done': done,
  };

  factory OnboardingProgress.fromJson(Map<String, Object?> json) {
    final step = json['step'];
    final answer = json['answer'];
    final character = json['character'];
    final done = json['done'];
    return OnboardingProgress(
      step: step is int ? step.clamp(0, 4) : 0,
      answer: answer is String ? answer : '',
      character: character is String ? character : null,
      done: done is bool ? done : false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OnboardingProgress &&
          other.step == step &&
          other.answer == answer &&
          other.character == character &&
          other.done == done;

  @override
  int get hashCode =>
      Object.hash(OnboardingProgress, step, answer, character, done);

  @override
  String toString() =>
      'OnboardingProgress(step: $step, answer: $answer, '
      'character: $character, done: $done)';
}

/// Keeps each player's onboarding progress on the phone.
abstract interface class OnboardingStore {
  Future<OnboardingProgress> read(String userId);

  Future<void> write(String userId, OnboardingProgress progress);
}

class SharedPreferencesOnboardingStore implements OnboardingStore {
  SharedPreferencesOnboardingStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  String _key(String userId) => 'onboarding_$userId';

  @override
  Future<OnboardingProgress> read(String userId) async {
    final raw = await _preferences.getString(_key(userId));
    if (raw == null) return const OnboardingProgress();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return OnboardingProgress.fromJson(decoded);
      }
      if (decoded is Map) {
        return OnboardingProgress.fromJson(Map<String, Object?>.from(decoded));
      }
      return const OnboardingProgress();
    } on FormatException {
      return const OnboardingProgress();
    }
  }

  @override
  Future<void> write(String userId, OnboardingProgress progress) =>
      _preferences.setString(_key(userId), jsonEncode(progress.toJson()));
}
