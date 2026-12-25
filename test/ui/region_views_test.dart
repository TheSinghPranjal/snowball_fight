import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/app/router/app_router.dart';
import 'package:snowball_fight/data/models/save_data.dart';
import 'package:snowball_fight/features/gameplay/game/hud_state.dart';
import 'package:snowball_fight/features/gameplay/game/snowball_game.dart';

import '../helpers/battle_harness.dart' show loadCampaign;
import 'app_harness.dart';

SnowballGame gameOf(WidgetTester t) =>
    t.widget<GameWidget<SnowballGame>>(find.byType(GameWidget<SnowballGame>)).game!;

Future<SnowballGame> startBattle(WidgetTester t) async {
  for (var i = 0; i < 60; i++) {
    await settle(t, rounds: 1);
    if (gameOf(t).hud.value.phase == BattlePhase.playing) break;
  }
  return gameOf(t);
}

Future<void> play(WidgetTester t, double seconds) async {
  for (var s = 0.0; s < seconds; s += 1 / 60) {
    await t.pump(const Duration(microseconds: 16667));
  }
}

void main() {
  for (final region in ['w1_l05', 'w2_l06', 'w3_l07', 'w4_l04']) {
    testWidgets('$region fills phones and tablets, upright or not', (t) async {
      for (final (name, size) in [
        ('phone', const Size(844, 390)),
        ('ipad', const Size(1376, 1032)),
        ('ipad_upright', const Size(1032, 1376)),
      ]) {
        await pumpApp(t, location: Routes.battle(region), save: SaveData(
          tutorialDone: true,
          levelStars: {for (final l in loadCampaign().levels) l.id: 2},
        ), size: size);
        final g = await startBattle(t);
        await play(t, 1);
        expect(g.canvasSize.x, greaterThan(0));
        expect(g.canvasSize.x / g.canvasSize.y, closeTo(size.width / size.height, .01));
        await shot(t, 'region_${region}_$name');
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      }
    });
  }
}
