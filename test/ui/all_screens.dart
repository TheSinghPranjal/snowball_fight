import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/app/router/app_router.dart';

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
  for (final r in routes.entries) {
    testWidgets('${r.key} fits $sizeName', (tester) async {
      await pumpApp(tester, location: r.value, save: midGameSave(), size: size);
      expect(tester.takeException(), isNull);
      await shot(tester, '${sizeName}_${r.key}');
    });
  }
}
