import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/game_audio.dart';

import 'support/fakes.dart';

void main() {
  late FakeGameAudioBackend backend;
  late GameAudio audio;

  setUp(() {
    backend = FakeGameAudioBackend();
    audio = GameAudio(backend: backend, gameStartDelay: Duration.zero);
  });

  test('the lobby stays silent and entering it once is enough', () async {
    await audio.playMenuMusic();
    await audio.playMenuMusic();

    expect(backend.calls, ['stopOneShot', 'stopLoop']);
    expect(backend.played, isEmpty);
  });

  test('a game plays the start sting and then loops the game track', () async {
    await audio.playMenuMusic();
    backend.calls.clear();

    await audio.startGameMusic();
    await audio.startGameMusic();

    expect(backend.played, ['once:$kGameStartTrack', 'loop:$kGameTrack']);
    expect(
      backend.calls.where((call) => call == 'once:$kGameStartTrack'),
      hasLength(1),
    );
  });

  test(
    'opening the recap swaps to its track and closing restores game',
    () async {
      await audio.startGameMusic();
      backend.calls.clear();

      await audio.enterRecap();
      expect(backend.played, ['loop:$kRecapTrack']);

      backend.calls.clear();
      await audio.exitRecap();
      expect(backend.played, ['loop:$kGameTrack']);
    },
  );

  test('opening the recap from the menu returns to silence', () async {
    await audio.playMenuMusic();
    await audio.enterRecap();
    backend.calls.clear();

    await audio.exitRecap();

    expect(backend.played, isEmpty);
    expect(backend.calls, ['stopLoop']);
  });

  test(
    'muting silences without stopping the track and can be undone',
    () async {
      await audio.startGameMusic();
      backend.calls.clear();

      await audio.setMuted(true);
      expect(audio.muted, isTrue);
      expect(backend.muted, isTrue);
      expect(backend.played, isEmpty);

      await audio.setMuted(false);
      expect(audio.muted, isFalse);
      expect(backend.muted, isFalse);
    },
  );

  test('leaving a game stops its loop but leaves the lobby silent', () async {
    await audio.playMenuMusic();
    backend.calls.clear();

    await audio.stopGameMusic();
    expect(backend.calls, isEmpty);

    await audio.startGameMusic();
    backend.calls.clear();
    await audio.stopGameMusic();
    expect(backend.played, isEmpty);
    expect(backend.calls, ['stopOneShot', 'stopLoop']);
  });
}
