import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/player_character.dart';
import '../../core/player_name.dart';
import '../onboarding/onboarding_store.dart';
import 'player_character_store.dart';
import 'player_name_store.dart';
import 'session_repository.dart';

/// Sign-in, player name, chosen character and onboarding state for the app.
/// The player never sees a login form: the app restores the stored session or
/// creates an anonymous one on first launch.
sealed class SessionState {
  const SessionState();
}

final class SessionStarting extends SessionState {
  const SessionStarting();
}

final class SessionSignedIn extends SessionState {
  const SessionSignedIn(
    this.userId, {
    this.name,
    this.character = 'ada',
    this.onboarded = false,
    this.onboarding = const OnboardingProgress(),
  });

  /// The Serverpod auth user id (UUID string).
  final String userId;

  /// The name the player picked, or null on the first run.
  final String? name;

  /// The wobbo character the player picked, or the stable fallback.
  final String character;

  /// True once the first-run flow's result step has been left for Home or Join.
  final bool onboarded;

  /// The saved onboarding progress, used when the first-run flow resumes.
  final OnboardingProgress onboarding;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionSignedIn &&
          other.userId == userId &&
          other.name == name &&
          other.character == character &&
          other.onboarded == onboarded &&
          other.onboarding == onboarding;

  @override
  int get hashCode => Object.hash(
    SessionSignedIn,
    userId,
    name,
    character,
    onboarded,
    onboarding,
  );
}

final class SessionFailed extends SessionState {
  const SessionFailed(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionFailed && other.message == message;

  @override
  int get hashCode => Object.hash(SessionFailed, message);
}

class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this.repository,
    required this.nameStore,
    required this.characterStore,
    required this.onboardingStore,
  }) : super(const SessionStarting());

  final SessionRepository repository;
  final PlayerNameStore nameStore;
  final PlayerCharacterStore characterStore;
  final OnboardingStore onboardingStore;

  /// Restores the stored session, then reads the player's name, character and
  /// onboarding progress. Safe to call again after [SessionFailed].
  Future<void> start() async {
    emit(const SessionStarting());
    try {
      final userId =
          await repository.restore() ?? await repository.signInAnonymously();
      String? name;
      try {
        name = await nameStore.read(userId);
      } on Exception {
        // A missing or unreadable name is the same as a first run: ask again.
        name = null;
      }
      final cleanName = _cleanOrNull(name);

      String? storedCharacter;
      try {
        storedCharacter = await characterStore.read(userId);
      } on Exception {
        storedCharacter = null;
      }

      var onboarding = const OnboardingProgress();
      try {
        onboarding = await onboardingStore.read(userId);
      } on Exception {
        onboarding = const OnboardingProgress();
      }

      final picked = storedCharacter ?? onboarding.character;
      final character = picked != null && isPlayerCharacter(picked)
          ? picked
          : defaultCharacterFor(userId);
      // Players from before the first-run flow have a name and no progress;
      // they go straight Home instead of seeing onboarding again. A result
      // without a name can never skip the flow.
      final onboarded =
          cleanName != null &&
          (onboarding.done ||
              (onboarding.step == 0 &&
                  onboarding.character == null &&
                  onboarding.answer.isEmpty));

      if (isClosed) return;
      emit(
        SessionSignedIn(
          userId,
          name: cleanName,
          character: character,
          onboarded: onboarded,
          onboarding: onboarding,
        ),
      );
    } on Exception {
      if (isClosed) return;
      emit(
        const SessionFailed(
          'Could not start a session. Check your connection and try again.',
        ),
      );
    }
  }

  /// Validates, saves and publishes the player's name. Throws
  /// [ArgumentError] when [raw] breaks the rules, and lets storage errors
  /// through so the screen can tell the player.
  Future<void> setName(String raw) async {
    final current = state;
    if (current is! SessionSignedIn) {
      throw StateError('No signed-in player to name.');
    }
    final error = PlayerName.validate(raw);
    if (error != null) throw ArgumentError(error);

    final clean = PlayerName.normalize(raw);
    await nameStore.write(current.userId, clean);
    if (isClosed) return;
    emit(
      SessionSignedIn(
        current.userId,
        name: clean,
        character: current.character,
        onboarded: current.onboarded,
        onboarding: current.onboarding,
      ),
    );
  }

  /// Saves and publishes the character the player picked.
  Future<void> setCharacter(String character) async {
    final current = state;
    if (current is! SessionSignedIn) {
      throw StateError('No signed-in player to dress.');
    }
    if (!isPlayerCharacter(character)) {
      throw ArgumentError.value(character, 'character', 'Unknown character');
    }

    await characterStore.write(current.userId, character);
    if (isClosed) return;
    emit(
      SessionSignedIn(
        current.userId,
        name: current.name,
        character: character,
        onboarded: current.onboarded,
        onboarding: current.onboarding,
      ),
    );
  }

  /// Saves how far the first-run flow has got without changing the rest of
  /// the session, so Back and a killed app pick up at the same step.
  Future<void> saveOnboarding(OnboardingProgress progress) async {
    final current = state;
    if (current is! SessionSignedIn) return;
    await onboardingStore.write(current.userId, progress);
  }

  /// Marks the first-run flow finished and publishes the player for Home.
  Future<void> completeOnboarding(OnboardingProgress progress) async {
    final current = state;
    if (current is! SessionSignedIn) {
      throw StateError('No signed-in player to onboard.');
    }
    final done = progress.copyWith(done: true);
    await onboardingStore.write(current.userId, done);
    if (isClosed) return;
    emit(
      SessionSignedIn(
        current.userId,
        name: current.name,
        character: current.character,
        onboarded: true,
        onboarding: done,
      ),
    );
  }

  String? _cleanOrNull(String? raw) {
    if (raw == null) return null;
    if (PlayerName.validate(raw) != null) return null;
    return PlayerName.normalize(raw);
  }
}
