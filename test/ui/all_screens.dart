import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/app/router/app_router.dart';

import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:snowball_fight/features/settings/settings_controller.dart';

import 'app_harness.dart';

/// Every menu at every screen shape. Any overflow or exception fails.
void testAllScreens(String sizeName, Size size) {
  final routes = {
    'home': Routes.home,
    'map': Routes.map,
    'levels': Routes.region('bay'),
    'shop': Routes.itemShop,
    'defence': Routes.defenseShop,
    'bag': Routes.inventory,
    'daily': Routes.daily,
    'missions': Routes.missions,
    'badges': Routes.achievements,
    'profile': Routes.profile,
    'settings': Routes.settings,
    'howto': Routes.howToPlay,
  };
  for (final (mode, r) in [
    for (final m in [ThemeMode.light, ThemeMode.dark])
      for (final r in routes.entries) (m, r),
  ]) {
    testWidgets('${r.key} fits $sizeName, ${mode.name}', (tester) async {
      await pumpApp(tester, location: r.value, save: midGameSave(), size: size, settings: GameSettings(themeMode: mode));
      expect(tester.takeException(), isNull);
      await shot(tester, '${mode == ThemeMode.dark ? 'dark_' : ''}${sizeName}_${r.key}');
    });
  }
}
