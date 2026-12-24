enum Sfx {
  prepare,
  throwBall('throw'),
  impact,
  step,
  dodge,
  hurt,
  aurora,
  dragon,
  icicle,
  coin,
  click,
  victory,
  defeat,
  purchase,
  achievement,
  shield;

  const Sfx([this._file]);
  final String? _file;
  String get file => 'sfx/${_file ?? name}.wav';
}

enum Music {
  home,
  village,
  forest,
  bay,
  castle,
  boss;

  String get file => 'music/$name.mp3';
}

/// Audio as the rest of the game sees it.
abstract interface class GameAudio {
  void configure({required bool musicEnabled, required bool soundEnabled});
  void play(Sfx sfx, {double volume});

  /// Starts [track], or keeps it going if it is already the current one.
  void playMusic(Music track);
  void setPaused({required bool paused});
  Future<void> dispose();
}

class SilentAudio implements GameAudio {
  final List<Sfx> played = [];

  @override
  void configure({required bool musicEnabled, required bool soundEnabled}) {}
  @override
  void play(Sfx sfx, {double volume = 1}) => played.add(sfx);
  @override
  void playMusic(Music track) {}
  @override
  void setPaused({required bool paused}) {}
  @override
  Future<void> dispose() async {}
}
