import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/player_character.dart';
import 'package:gwarere/features/onboarding/onboarding_store.dart';
import 'package:gwarere/features/session/session_cubit.dart';

import 'support/fakes.dart';

void main() {
  late FakeSessionRepository repository;
  late InMemoryPlayerNameStore nameStore;
  late InMemoryPlayerCharacterStore characterStore;
  late InMemoryOnboardingStore onboardingStore;

  setUp(() {
    repository = FakeSessionRepository();
    nameStore = InMemoryPlayerNameStore();
    characterStore = InMemoryPlayerCharacterStore();
    onboardingStore = InMemoryOnboardingStore();
  });

  SessionCubit build() => SessionCubit(
    repository: repository,
    nameStore: nameStore,
    characterStore: characterStore,
    onboardingStore: onboardingStore,
  );

  blocTest<SessionCubit, SessionState>(
    'restores a stored session and name without signing in again',
    setUp: () {
      repository.storedUserId = 'returning-user';
      nameStore.names['returning-user'] = 'Ada';
    },
    build: build,
    act: (cubit) => cubit.start(),
    expect: () => [
      const SessionStarting(),
      SessionSignedIn(
        'returning-user',
        name: 'Ada',
        character: defaultCharacterFor('returning-user'),
        onboarded: true,
      ),
    ],
    verify: (_) {
      expect(repository.restoreCalls, 1);
      expect(repository.signInCalls, 0);
    },
  );

  blocTest<SessionCubit, SessionState>(
    'signs in anonymously on first launch and asks for a name',
    build: build,
    act: (cubit) => cubit.start(),
    expect: () => [
      const SessionStarting(),
      SessionSignedIn(
        'new-user',
        character: defaultCharacterFor('new-user'),
      ),
    ],
    verify: (_) {
      expect(repository.restoreCalls, 1);
      expect(repository.signInCalls, 1);
    },
  );

  blocTest<SessionCubit, SessionState>(
    'asks for a name again when the stored one cannot be read',
    setUp: () {
      repository.storedUserId = 'returning-user';
      nameStore.readError = Exception('storage unavailable');
    },
    build: build,
    act: (cubit) => cubit.start(),
    expect: () => [
      const SessionStarting(),
      SessionSignedIn(
        'returning-user',
        character: defaultCharacterFor('returning-user'),
      ),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'ignores a stored name that breaks the rules',
    setUp: () {
      repository.storedUserId = 'returning-user';
      nameStore.names['returning-user'] = '   ';
    },
    build: build,
    act: (cubit) => cubit.start(),
    expect: () => [
      const SessionStarting(),
      SessionSignedIn(
        'returning-user',
        character: defaultCharacterFor('returning-user'),
      ),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'saves and publishes a cleaned name with Yoruba marks',
    setUp: () {
      repository.storedUserId = 'returning-user';
    },
    build: build,
    act: (cubit) async {
      await cubit.start();
      await cubit.setName('  Adéọlá   Ọ̀ṣun ');
    },
    expect: () => [
      const SessionStarting(),
      SessionSignedIn(
        'returning-user',
        character: defaultCharacterFor('returning-user'),
      ),
      SessionSignedIn(
        'returning-user',
        name: 'Adéọlá Ọ̀ṣun',
        character: defaultCharacterFor('returning-user'),
      ),
    ],
    verify: (_) {
      expect(nameStore.names['returning-user'], 'Adéọlá Ọ̀ṣun');
      expect(nameStore.writeCalls, 1);
    },
  );

  blocTest<SessionCubit, SessionState>(
    'refuses an empty name without touching storage',
    setUp: () {
      repository.storedUserId = 'returning-user';
    },
    build: build,
    act: (cubit) async {
      await cubit.start();
      await cubit.setName('   ');
    },
    expect: () => [
      const SessionStarting(),
      SessionSignedIn(
        'returning-user',
        character: defaultCharacterFor('returning-user'),
      ),
    ],
    errors: () => [isA<ArgumentError>()],
    verify: (_) {
      expect(nameStore.writeCalls, 0);
    },
  );

  test('keeps the old name when storage fails', () async {
    repository.storedUserId = 'returning-user';
    nameStore.names['returning-user'] = 'Ada';
    nameStore.writeError = Exception('disk full');
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.start();
    await expectLater(cubit.setName('Tobi'), throwsA(isA<Exception>()));

    expect(
      cubit.state,
      SessionSignedIn(
        'returning-user',
        name: 'Ada',
        character: defaultCharacterFor('returning-user'),
        onboarded: true,
      ),
    );
  });

  blocTest<SessionCubit, SessionState>(
    'saves and publishes a picked character',
    setUp: () => repository.storedUserId = 'returning-user',
    build: build,
    act: (cubit) async {
      await cubit.start();
      await cubit.setCharacter('tomiwa');
    },
    expect: () => [
      const SessionStarting(),
      SessionSignedIn(
        'returning-user',
        character: defaultCharacterFor('returning-user'),
      ),
      const SessionSignedIn('returning-user', character: 'tomiwa'),
    ],
    verify: (_) {
      expect(characterStore.characters['returning-user'], 'tomiwa');
    },
  );

  test('refuses a character that is not a player character', () async {
    repository.storedUserId = 'returning-user';
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.start();

    await expectLater(
      cubit.setCharacter('dragon'),
      throwsA(isA<ArgumentError>()),
    );
    expect(characterStore.writeCalls, 0);
  });

  test('restores progress from the middle of onboarding', () async {
    repository.storedUserId = 'returning-user';
    final progress = const OnboardingProgress(
      step: 3,
      answer: 'Tiger',
      character: 'leila',
    );
    onboardingStore.progress['returning-user'] = progress;
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.start();

    expect(
      cubit.state,
      const SessionSignedIn(
        'returning-user',
        character: 'leila',
        onboarding: OnboardingProgress(
          step: 3,
          answer: 'Tiger',
          character: 'leila',
        ),
      ),
    );
  });

  blocTest<SessionCubit, SessionState>(
    'saves progress and marks onboarding done for the result card',
    setUp: () => repository.storedUserId = 'returning-user',
    build: build,
    act: (cubit) async {
      await cubit.start();
      await cubit.setCharacter('kofi');
      await cubit.saveOnboarding(
        const OnboardingProgress(step: 2, character: 'kofi'),
      );
      await cubit.completeOnboarding(
        const OnboardingProgress(step: 4, answer: 'Tiger', character: 'kofi'),
      );
    },
    expect: () => [
      const SessionStarting(),
      SessionSignedIn(
        'returning-user',
        character: defaultCharacterFor('returning-user'),
      ),
      const SessionSignedIn('returning-user', character: 'kofi'),
      const SessionSignedIn(
        'returning-user',
        character: 'kofi',
        onboarded: true,
        onboarding: OnboardingProgress(
          step: 4,
          answer: 'Tiger',
          character: 'kofi',
          done: true,
        ),
      ),
    ],
    verify: (_) {
      expect(
        onboardingStore.progress['returning-user'],
        const OnboardingProgress(
          step: 4,
          answer: 'Tiger',
          character: 'kofi',
          done: true,
        ),
      );
    },
  );

  blocTest<SessionCubit, SessionState>(
    'shows a plain message when sign-in fails',
    setUp: () => repository.signInError = Exception('offline'),
    build: build,
    act: (cubit) => cubit.start(),
    expect: () => const [
      SessionStarting(),
      SessionFailed(
        'Could not start a session. Check your connection and try again.',
      ),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'can try again after a failure',
    setUp: () => repository.signInError = Exception('offline'),
    build: build,
    act: (cubit) async {
      await cubit.start();
      await cubit.start();
    },
    expect: () => [
      const SessionStarting(),
      const SessionFailed(
        'Could not start a session. Check your connection and try again.',
      ),
      const SessionStarting(),
      SessionSignedIn('new-user', character: defaultCharacterFor('new-user')),
    ],
  );
}
