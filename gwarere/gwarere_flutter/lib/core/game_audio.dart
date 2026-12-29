import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Asset tracks bundled with the app. The names say when each is used:
/// a menu loop, the game-start sting, the in-game loop, and the track for the
/// recap.
const String kMenuTrack = 'audio/no_church_in_wild.mp3';
const String kGameStartTrack = 'audio/game-start.mp3';
const String kGameTrack = 'audio/during_game.mp3';
const String kRecapTrack = 'audio/dont_use.wav';

/// The small surface [GameAudio] needs from a player. Tests use a fake; the
/// app uses [AssetGameAudioBackend].
abstract interface class GameAudioBackend {
  Future<void> playLoop(String track);
  Future<void> playOnce(String track);
  Future<void> stopLoop();
  Future<void> stopOneShot();
  Future<void> setMuted(bool muted);
  Future<void> dispose();
}

/// Plays bundled audio with `audioplayers`.
class AssetGameAudioBackend implements GameAudioBackend {
  AssetGameAudioBackend();

  final AudioPlayer _loop = AudioPlayer();
  final AudioPlayer _oneShot = AudioPlayer();
  bool _muted = false;

  double get _volume => _muted ? 0 : 1;

  @override
  Future<void> playLoop(String track) async {
    await _loop.stop();
    await _loop.setReleaseMode(ReleaseMode.loop);
    await _loop.setVolume(_volume);
    await _loop.play(AssetSource(track));
  }

  @override
  Future<void> playOnce(String track) async {
    await _oneShot.stop();
    await _oneShot.setReleaseMode(ReleaseMode.release);
    await _oneShot.setVolume(_volume);
    await _oneShot.play(AssetSource(track));
  }

  @override
  Future<void> stopLoop() => _loop.stop();

  @override
  Future<void> stopOneShot() => _oneShot.stop();

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    await _loop.setVolume(_volume);
    await _oneShot.setVolume(_volume);
  }

  @override
  Future<void> dispose() async {
    await _loop.dispose();
    await _oneShot.dispose();
  }
}

enum _AudioMode { silent, menu, game, recap }

/// Owns the app's music routing and mute state.
///
/// The menu plays [kMenuTrack] in a loop. Entering a game plays the short
/// [kGameStartTrack], then loops [kGameTrack]. Opening the recap swaps to
/// [kRecapTrack] and closing it brings the game music back. Muting silences
/// the current track without forgetting where playback was.
class GameAudio {
  GameAudio({
    GameAudioBackend? backend,
    this.gameStartDelay = const Duration(milliseconds: 2850),
  }) {
    _backend = backend;
  }

  /// The app-wide instance. It has no backend in widget tests, so audio calls
  /// are quiet no-ops there; `main` attaches the real backend on launch.
  static final GameAudio instance = GameAudio();

  GameAudioBackend? _backend;
  final Duration gameStartDelay;

  bool _muted = false;
  _AudioMode _mode = _AudioMode.silent;
  _AudioMode? _beforeRecap;
  Timer? _introTimer;
  int _transition = 0;

  bool get muted => _muted;
  bool get isAttached => _backend != null;

  void attach(GameAudioBackend backend) {
    _backend = backend;
    if (_muted) {
      unawaited(_invoke((b) => b.setMuted(true)));
    }
  }

  /// Detaches the backend and clears pending playback. Mainly for tests.
  void detach() {
    _introTimer?.cancel();
    _introTimer = null;
    _transition++;
    _mode = _AudioMode.silent;
    _beforeRecap = null;
    _muted = false;
    _backend = null;
  }

  Future<void> _invoke(
    Future<void> Function(GameAudioBackend backend) action,
  ) async {
    final backend = _backend;
    if (backend == null) return;
    try {
      await action(backend);
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Game audio failed: $error\n$stackTrace');
      }
    }
  }

  Future<void> _playLoop(String track, int token) async {
    await _invoke((backend) async {
      await backend.stopLoop();
      if (token != _transition) return;
      await backend.playLoop(track);
    });
  }

  /// Starts the looping home/lobby track. Calling it again does nothing.
  Future<void> playMenuMusic() async {
    if (_backend == null || _mode == _AudioMode.menu) return;
    _introTimer?.cancel();
    _introTimer = null;
    final token = ++_transition;
    _mode = _AudioMode.menu;
    _beforeRecap = null;
    await _invoke((backend) async {
      await backend.stopOneShot();
      await backend.stopLoop();
      if (token != _transition) return;
      await backend.playLoop(kMenuTrack);
    });
  }

  /// Plays the game-start sting once, then loops the in-game track.
  Future<void> startGameMusic() async {
    if (_backend == null || _mode == _AudioMode.game) return;
    if (_mode == _AudioMode.recap && _beforeRecap == _AudioMode.game) return;
    _introTimer?.cancel();
    _introTimer = null;
    final token = ++_transition;
    _mode = _AudioMode.game;
    _beforeRecap = null;
    await _invoke((backend) async {
      await backend.stopOneShot();
      await backend.stopLoop();
      if (token != _transition) return;
      await backend.playOnce(kGameStartTrack);
    });
    if (token != _transition || _mode != _AudioMode.game) return;
    if (gameStartDelay == Duration.zero) {
      await _playLoop(kGameTrack, token);
      return;
    }
    _introTimer = Timer(gameStartDelay, () {
      unawaited(_playLoop(kGameTrack, token));
    });
  }

  /// Stops game and recap music. Menu music, if already playing, is kept.
  Future<void> stopGameMusic() async {
    if (_backend == null ||
        (_mode != _AudioMode.game && _mode != _AudioMode.recap)) {
      return;
    }
    _introTimer?.cancel();
    _introTimer = null;
    _transition++;
    _mode = _AudioMode.silent;
    _beforeRecap = null;
    await _invoke((backend) async {
      await backend.stopOneShot();
      await backend.stopLoop();
    });
  }

  /// Swaps the game loop for the recap track. Closing the recap with
  /// [exitRecap] brings the game loop back.
  Future<void> enterRecap() async {
    if (_backend == null || _mode == _AudioMode.recap) return;
    _beforeRecap = _mode;
    _introTimer?.cancel();
    _introTimer = null;
    final token = ++_transition;
    _mode = _AudioMode.recap;
    await _invoke((backend) async {
      await backend.stopOneShot();
      await backend.stopLoop();
      if (token != _transition) return;
      await backend.playLoop(kRecapTrack);
    });
  }

  Future<void> exitRecap() async {
    if (_backend == null || _mode != _AudioMode.recap) return;
    final previous = _beforeRecap ?? _AudioMode.silent;
    _beforeRecap = null;
    _introTimer?.cancel();
    _introTimer = null;
    final token = ++_transition;
    switch (previous) {
      case _AudioMode.game:
        _mode = _AudioMode.game;
        await _invoke((backend) async {
          await backend.stopLoop();
          if (token != _transition) return;
          await backend.playLoop(kGameTrack);
        });
      case _AudioMode.menu:
        _mode = _AudioMode.menu;
        await _invoke((backend) async {
          await backend.stopLoop();
          if (token != _transition) return;
          await backend.playLoop(kMenuTrack);
        });
      case _AudioMode.recap:
      case _AudioMode.silent:
        _mode = _AudioMode.silent;
        await _invoke((backend) async {
          await backend.stopLoop();
        });
    }
  }

  Future<void> setMuted(bool muted) async {
    if (_muted == muted) return;
    _muted = muted;
    await _invoke((backend) => backend.setMuted(muted));
  }

  /// Stops everything, including menu music.
  Future<void> stopAll() async {
    if (_backend == null) return;
    _introTimer?.cancel();
    _introTimer = null;
    _transition++;
    _mode = _AudioMode.silent;
    _beforeRecap = null;
    await _invoke((backend) async {
      await backend.stopOneShot();
      await backend.stopLoop();
    });
  }
}
