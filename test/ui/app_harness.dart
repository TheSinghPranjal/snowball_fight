import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snowball_fight/app/app.dart';
import 'package:snowball_fight/app/providers.dart';
import 'package:snowball_fight/app/router/app_router.dart';
import 'package:snowball_fight/core/audio/game_audio.dart';
import 'package:snowball_fight/core/storage/save_store.dart';
import 'package:snowball_fight/data/models/save_data.dart';
import 'package:snowball_fight/features/settings/settings_controller.dart';

import '../helpers/battle_harness.dart';

final _boundary = GlobalKey();
bool _fontsLoaded = false;

class TestApp {
  TestApp(this.container, this.saves, this.audio);

  final ProviderContainer container;
  final MemorySaveStore saves;
  final SilentAudio audio;

  SaveData get save => container.read(progressProvider);
}

/// A save from someone halfway through the third region.
SaveData midGameSave() {
  final campaign = loadCampaign();
  return SaveData(
    coins: 480,
    levelStars: {
      for (final (i, l) in campaign.levels.take(27).indexed) l.id: 1 + (i * 7) % 3,
    },
    lastLevelId: 'w3_l06',
    tutorialDone: true,
    inventory: const {'mega_snowball': 4, 'rainbow_snowball': 2, 'health_cocoa': 3, 'winter_shield': 1, 'snow_boots': 2, 'warm_mittens': 1},
    equipped: const ['mega_snowball', 'rainbow_snowball', 'health_cocoa', 'winter_shield', 'warm_mittens'],
    achievements: const ['first_snowball', 'aurora_expert', 'snowball_champion'],
    counters: const {'hits': 212, 'wins': 31, 'dodges': 17, 'champions': 2, 'auroras': 6, 'iceDragons': 3, 'longHits': 8, 'threeStars': 6},
    dailyIndex: 3,
  );
}

Future<TestApp> pumpApp(
  WidgetTester tester, {
  String location = Routes.home,
  SaveData? save,
  GameSettings settings = const GameSettings(),
  Size size = const Size(844, 390),
  DateTime Function()? clock,
}) async {
  if (!_fontsLoaded) {
    _fontsLoaded = true;
    for (final (family, file) in [('PatrickHand', 'PatrickHand-Regular'), ('Sniglet', 'Sniglet-ExtraBold')]) {
      await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/$file.ttf'))).load();
    }
  }
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  final saves = MemorySaveStore(save?.toJson());
  final audio = SilentAudio();
  final container = ProviderContainer(
    overrides: [
      campaignProvider.overrideWithValue(loadCampaign()),
      saveStoreProvider.overrideWithValue(saves),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore(settings)),
      audioProvider.overrideWithValue(audio),
      if (clock != null) clockProvider.overrideWithValue(clock),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: UncontrolledProviderScope(
        container: container,
        child: SnowballFightApp(initialLocation: location),
      ),
    ),
  );
  await settle(tester);
  return TestApp(container, saves, audio);
}

/// Menus animate forever, so this lets images load and transitions finish.
Future<void> settle(WidgetTester tester, {int rounds = 5}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump(const Duration(milliseconds: 130));
  }
}

/// Writes a PNG when SHOT_DIR is set; otherwise does nothing.
Future<void> shot(WidgetTester tester, String name) async {
  final dir = Platform.environment['SHOT_DIR'];
  if (dir == null) return;
  final box = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await box.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}
