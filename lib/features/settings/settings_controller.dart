import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/providers.dart';
import '../gameplay/domain/entities/difficulty.dart';

class GameSettings {
  const GameSettings({
    this.music = true,
    this.sound = true,
    this.vibration = true,
    this.simpleThrow = false,
    this.releaseToThrow = false,
    this.dodgeHelper = true,
    this.difficulty = GameDifficulty.normal,
  });

  final bool music;
  final bool sound;
  final bool vibration;

  /// Tap a target and the game works out the arc.
  final bool simpleThrow;

  /// Lifting the finger throws, instead of tapping THROW.
  final bool releaseToThrow;

  /// Shows where incoming snowballs will land.
  final bool dodgeHelper;
  final GameDifficulty difficulty;

  GameSettings copyWith({
    bool? music,
    bool? sound,
    bool? vibration,
    bool? simpleThrow,
    bool? releaseToThrow,
    bool? dodgeHelper,
    GameDifficulty? difficulty,
  }) => GameSettings(
    music: music ?? this.music,
    sound: sound ?? this.sound,
    vibration: vibration ?? this.vibration,
    simpleThrow: simpleThrow ?? this.simpleThrow,
    releaseToThrow: releaseToThrow ?? this.releaseToThrow,
    dodgeHelper: dodgeHelper ?? this.dodgeHelper,
    difficulty: difficulty ?? this.difficulty,
  );
}

abstract interface class SettingsStore {
  GameSettings read();
  Future<void> write(GameSettings settings);
}

class PrefsSettingsStore implements SettingsStore {
  PrefsSettingsStore(this._prefs);

  final SharedPreferencesWithCache _prefs;

  static Future<PrefsSettingsStore> open() async => PrefsSettingsStore(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    ),
  );

  @override
  GameSettings read() {
    const d = GameSettings();
    return GameSettings(
      music: _prefs.getBool('music') ?? d.music,
      sound: _prefs.getBool('sound') ?? d.sound,
      vibration: _prefs.getBool('vibration') ?? d.vibration,
      simpleThrow: _prefs.getBool('simpleThrow') ?? d.simpleThrow,
      releaseToThrow: _prefs.getBool('releaseToThrow') ?? d.releaseToThrow,
      dodgeHelper: _prefs.getBool('dodgeHelper') ?? d.dodgeHelper,
      difficulty:
          GameDifficulty.values.asNameMap()[_prefs.getString('difficulty')] ??
          d.difficulty,
    );
  }

  @override
  Future<void> write(GameSettings s) => Future.wait([
    _prefs.setBool('music', s.music),
    _prefs.setBool('sound', s.sound),
    _prefs.setBool('vibration', s.vibration),
    _prefs.setBool('simpleThrow', s.simpleThrow),
    _prefs.setBool('releaseToThrow', s.releaseToThrow),
    _prefs.setBool('dodgeHelper', s.dodgeHelper),
    _prefs.setString('difficulty', s.difficulty.name),
  ]);
}

class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([this.value = const GameSettings()]);
  GameSettings value;

  @override
  GameSettings read() => value;
  @override
  Future<void> write(GameSettings settings) async => value = settings;
}

class SettingsController extends Notifier<GameSettings> {
  @override
  GameSettings build() {
    final settings = ref.watch(settingsStoreProvider).read();
    _applyAudio(settings);
    return settings;
  }

  void _applyAudio(GameSettings s) => ref
      .read(audioProvider)
      .configure(musicEnabled: s.music, soundEnabled: s.sound);

  Future<void> change(GameSettings Function(GameSettings) edit) {
    state = edit(state);
    _applyAudio(state);
    return ref.read(settingsStoreProvider).write(state);
  }
}
