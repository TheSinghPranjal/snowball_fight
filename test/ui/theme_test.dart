import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snowball_fight/app/providers.dart';
import 'package:snowball_fight/app/router/app_router.dart';
import 'package:snowball_fight/app/theme/palette.dart';
import 'package:snowball_fight/features/gameplay/game/hud_state.dart';
import 'package:snowball_fight/features/settings/settings_controller.dart';

import 'app_harness.dart';
import 'battle_flow_test.dart' show gameOf, play, startBattle;

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

Color inkOf(WidgetTester t, String text) => t.widget<Text>(find.text(text).first).style!.color!;
Brightness brightnessOf(WidgetTester t, String text) => Theme.of(t.element(find.text(text).first)).brightness;

void main() {
  test('dark colours are readable', () {
    for (final surface in [NightPalette.surface, NightPalette.disabled]) {
      expect(contrast(NightPalette.text, surface), greaterThan(4.5));
      expect(contrast(NightPalette.textSoft, surface), greaterThan(4.5));
    }
    expect(contrast(Palette.ink, NightPalette.track), greaterThan(4.5));
  });

  testWidgets('Settings switches Light, Dark and System at once', (t) async {
    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    final app = await pumpApp(t, location: Routes.settings, save: midGameSave());
    final store = app.container.read(settingsStoreProvider);
    expect(store.read().themeMode, ThemeMode.system);
    expect(inkOf(t, 'Music'), Palette.ink);

    await t.ensureVisible(find.text('Dark'));
    await settle(t);
    await t.tap(find.text('Dark'));
    await settle(t);
    expect(store.read().themeMode, ThemeMode.dark);
    expect(inkOf(t, 'Music'), NightPalette.text);
    expect(inkOf(t, 'Gentle'), Palette.ink, reason: 'bright buttons keep dark ink');

    await t.tap(find.text('Light'));
    await settle(t);
    expect(store.read().themeMode, ThemeMode.light);
    expect(inkOf(t, 'Music'), Palette.ink);

    await t.tap(find.text('System'));
    await settle(t);
    expect(store.read().themeMode, ThemeMode.system);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await settle(t);
    expect(brightnessOf(t, 'Music'), Brightness.dark, reason: 'follows the device live');
  });

  testWidgets('dialogs, messages and licences are dark too', (t) async {
    await pumpApp(t, location: Routes.settings, save: midGameSave(), settings: const GameSettings(themeMode: ThemeMode.dark));
    await t.ensureVisible(find.text('For grown-ups'));
    await t.tap(find.text('For grown-ups'));
    await settle(t);
    expect(inkOf(t, 'Ask a grown-up!'), NightPalette.text);
    expect(t.widget<TextField>(find.byType(TextField)).style!.color, NightPalette.text);
    await shot(t, 'dark_gate');
    final sum = t.widget<Text>(find.textContaining('What is')).data!;
    final n = RegExp(r'\d+').allMatches(sum).map((m) => int.parse(m[0]!)).toList();
    await t.enterText(find.byType(TextField), '${n[0] * n[1]}');
    await t.tap(find.text('Continue'));
    await settle(t);
    await shot(t, 'dark_grownups');
    await t.tap(find.text('Licences'));
    await settle(t, rounds: 8);
    expect(find.byType(LicensePage), findsOneWidget);
    expect(Theme.of(t.element(find.byType(LicensePage))).brightness, Brightness.dark);
    await shot(t, 'dark_licences');
    expect(t.takeException(), isNull);
  });

  testWidgets('battle, pause and results follow Dark Mode', (t) async {
    await pumpApp(t, location: Routes.battle('w3_l06'), save: midGameSave(), settings: const GameSettings(themeMode: ThemeMode.dark));
    final g = await startBattle(t);
    expect(g.hud.value.phase, BattlePhase.playing);
    await play(t, .5);
    await shot(t, 'dark_battle');
    await t.tap(find.bySemanticsLabel('Pause'));
    await settle(t, rounds: 2);
    expect(inkOf(t, 'Snack break!'), NightPalette.text);
    await shot(t, 'dark_pause');
    await t.tap(find.text('Keep playing'));
    await play(t, .2);
    gameOf(t).battle.lose();
    await play(t, 2.6);
    await settle(t);
    expect(inkOf(t, 'Good try!'), NightPalette.text);
    await shot(t, 'dark_result');
  });
}
