import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/game_audio.dart';
import '../core/storage/save_store.dart';
import '../features/gameplay/domain/entities/level_config.dart';
import '../features/profile/progress_controller.dart';
import '../features/settings/settings_controller.dart';
import '../data/models/save_data.dart';

/// Overridden in `main` (and in tests) once async start-up work is done.
final campaignProvider = Provider<Campaign>(
  (_) => throw UnimplementedError('campaignProvider must be overridden'),
);
final saveStoreProvider = Provider<SaveStore>(
  (_) => throw UnimplementedError('saveStoreProvider must be overridden'),
);
final settingsStoreProvider = Provider<SettingsStore>(
  (_) => throw UnimplementedError('settingsStoreProvider must be overridden'),
);
final audioProvider = Provider<GameAudio>((_) => SilentAudio());

/// The current time; replaced in tests to check daily features.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

final progressProvider = NotifierProvider<ProgressController, SaveData>(
  ProgressController.new,
);
final settingsProvider = NotifierProvider<SettingsController, GameSettings>(
  SettingsController.new,
);
