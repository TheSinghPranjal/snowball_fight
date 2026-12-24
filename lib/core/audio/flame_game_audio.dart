import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import 'game_audio.dart';

/// Plays pooled effects and one looping track. Audio problems are logged and
/// swallowed: a missing sound must never stop a battle.
class FlameGameAudio implements GameAudio {
  final Map<Sfx, AudioPool> _pools = {};
  bool _musicOn = true;
  bool _soundOn = true;
  bool _paused = false;
  Music? _track;

  /// Track commands run one at a time, so quick screen changes cannot leave
  /// two pieces of music fighting over one player.
  Future<void> _queue = Future.value();

  static const double _musicVolume = 0.38;

  Future<void> load() async {
    // Nothing shows the playback position, so do not ask for it every frame.
    await _guard(() async => FlameAudio.bgm.audioPlayer.positionUpdater = null);
    await Future.wait([
      for (final s in Sfx.values)
        _guard(() async {
          _pools[s] = await FlameAudio.createPool(
            s.file,
            minPlayers: 1,
            maxPlayers: s == Sfx.impact || s == Sfx.throwBall ? 4 : 2,
          );
        }),
    ]);
  }

  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Audio skipped: $e');
    }
  }

  void _enqueue(Future<void> Function() action) =>
      _queue = _queue.then((_) => _guard(action));

  @override
  void configure({required bool musicEnabled, required bool soundEnabled}) {
    _soundOn = soundEnabled;
    if (musicEnabled == _musicOn) return;
    _musicOn = musicEnabled;
    final track = _track;
    if (!musicEnabled) {
      _enqueue(FlameAudio.bgm.stop);
    } else if (track != null) {
      _track = null;
      playMusic(track);
    }
  }

  @override
  void play(Sfx sfx, {double volume = 1}) {
    if (!_soundOn || _paused) return;
    unawaited(_guard(() async => _pools[sfx]?.start(volume: volume)));
  }

  @override
  void playMusic(Music track) {
    if (_track == track) return;
    _track = track;
    if (!_musicOn) return;
    _enqueue(() async {
      if (_track != track || !_musicOn) return;
      await FlameAudio.bgm.play(track.file, volume: _musicVolume);
      if (_paused) await FlameAudio.bgm.pause();
    });
  }

  @override
  void setPaused({required bool paused}) {
    if (_paused == paused) return;
    _paused = paused;
    if (!_musicOn || _track == null) return;
    _enqueue(paused ? FlameAudio.bgm.pause : FlameAudio.bgm.resume);
  }

  @override
  Future<void> dispose() async {
    await _queue;
    await _guard(FlameAudio.bgm.stop);
    for (final p in _pools.values) {
      await _guard(p.dispose);
    }
    _pools.clear();
  }
}
