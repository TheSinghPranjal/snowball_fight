import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../core/audio/flame_game_audio.dart';
import '../core/storage/save_store.dart';
import '../data/repositories/campaign_repository.dart';
import '../features/gameplay/domain/entities/level_config.dart';
import '../features/gameplay/game/animation/fighter_anim.dart';
import '../features/settings/settings_controller.dart';
import 'app.dart';
import 'providers.dart';
import 'theme/palette.dart';
import 'widgets/fighter_view.dart';
import 'widgets/sketch_box.dart';
import 'widgets/story_background.dart';

typedef _Services = ({
  Campaign campaign,
  SaveStore saves,
  SettingsStore settings,
  FlameGameAudio audio,
});

/// Shows the splash while services start, then hands over to the app.
class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});

  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late final Future<_Services> _services = _start();

  /// Follows the device until the saved choice has been read.
  ThemeMode _themeMode = ThemeMode.system;

  Future<_Services> _start() async {
    final audio = FlameGameAudio();
    final results = await Future.wait<Object?>([
      const CampaignRepository().load(rootBundle),
      _openSaves(),
      _openSettings(),
      audio.load(),
      // Long enough to read the title, short enough not to bore anyone.
      Future<void>.delayed(const Duration(milliseconds: 1400)),
    ]);
    return (
      campaign: results[0]! as Campaign,
      saves: results[1]! as SaveStore,
      settings: results[2]! as SettingsStore,
      audio: audio,
    );
  }

  /// Storage trouble should not lock a child out of the game, so play goes on
  /// without saving. The next launch tries the disk again.
  static Future<SaveStore> _openSaves() async {
    try {
      final dir = await getApplicationSupportDirectory();
      return await HiveSaveStore.open(dir.path);
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Save file unavailable: $e');
      return MemorySaveStore();
    }
  }

  Future<SettingsStore> _openSettings() async {
    try {
      final store = await PrefsSettingsStore.open();
      if (mounted) setState(() => _themeMode = store.read().themeMode);
      return store;
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Settings unavailable: $e');
      return MemorySettingsStore();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _services,
    builder: (context, snapshot) {
      final s = snapshot.data;
      if (s == null) {
        return SplashScreen(
          themeMode: _themeMode,
          message: snapshot.hasError
              ? 'Oops! Please close the game and open it again.'
              : 'Rolling snowballs...',
        );
      }
      return ProviderScope(
        overrides: [
          campaignProvider.overrideWithValue(s.campaign),
          saveStoreProvider.overrideWithValue(s.saves),
          settingsStoreProvider.overrideWithValue(s.settings),
          audioProvider.overrideWithValue(s.audio),
        ],
        child: const SnowballFightApp(),
      );
    },
  );
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.message, this.themeMode = ThemeMode.system});

  final String message;
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: themeMode,
    home: Scaffold(
      body: StoryBackground(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GameLogo(size: 46),
                const FighterView(id: 'pip', anims: [FighterAnim.walk], size: 170),
                SketchBox(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  child: SketchText(message, style: AppText.body),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The title lettering: chunky, snowy and outlined.
class GameLogo extends StatelessWidget {
  const GameLogo({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    Widget line(String text, double fontSize, Color color) {
      final style = AppText.title.copyWith(fontSize: fontSize, letterSpacing: 1.5);
      return Stack(
        children: [
          Text(
            text,
            style: style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = fontSize * 0.24
                ..strokeJoin = StrokeJoin.round
                ..color = Palette.ink,
            ),
          ),
          Text(text, style: style.copyWith(color: color)),
        ],
      );
    }

    return Semantics(
      header: true,
      label: 'Snowball Fight, Winter Warriors',
      excludeSemantics: true,
      child: Transform.rotate(
        angle: -0.025,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            line('SNOWBALL FIGHT', size, Palette.snow),
            Transform.translate(
              offset: Offset(0, -size * 0.08),
              child: line('WINTER WARRIORS', size * 0.44, Palette.sunshine),
            ),
          ],
        ),
      ),
    );
  }
}
