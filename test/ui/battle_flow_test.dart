import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/app/router/app_router.dart';
import 'package:snowball_fight/data/models/save_data.dart';
import 'package:snowball_fight/features/gameplay/game/components/fighters/enemy.dart';
import 'package:snowball_fight/features/gameplay/game/hud_state.dart';
import 'package:snowball_fight/features/gameplay/game/snowball_game.dart';
import 'package:snowball_fight/features/settings/settings_controller.dart';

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

void knockOutAll(SnowballGame g) {
  for (final Enemy e in g.battle.activeEnemies.toList()) {
    g.battle.combat.damageEnemy(e, 9999);
  }
}

void main() {
  testWidgets('new player: Play, tutorial by touch, win, rewards, next', (t) async {
    final app = await pumpApp(t);
    await t.tap(find.text('PLAY'));
    await settle(t);
    final g = await startBattle(t);
    expect(find.text('Hold an arrow to walk!'), findsOneWidget);
    await shot(t, 'battle_1_tutorial');

    final walk = await t.startGesture(t.getCenter(find.bySemanticsLabel('Walk right')));
    await play(t, .4);
    expect(g.battle.player.velocityX, greaterThan(200));
    await walk.up();
    await play(t, .4);
    expect(g.battle.player.velocityX, 0);

    await t.tap(find.text('AIM'));
    await play(t, .3);
    expect(g.battle.player.aiming, isTrue);
    final power = g.battle.player.aimPower;
    await t.dragFrom(const Offset(420, 200), const Offset(60, -30));
    await play(t, .3);
    expect(g.battle.player.aimPower, greaterThan(power));
    expect(g.battle.player.aiming, isTrue, reason: 'waits for THROW');
    await shot(t, 'battle_2_aim');
    await t.tap(find.text('THROW'));
    await play(t, .4);
    expect(g.battle.stats.throws, 1);

    knockOutAll(g);
    // Paid at once, before the celebration ends.
    expect(app.save.levelStars, contains('w1_l01'));
    final coins = app.save.coins;
    expect(coins, greaterThan(SaveData.startingCoins));
    await t.pump();
    expect(app.saves.data!['coins'], coins);
    await play(t, 2.6);
    await settle(t, rounds: 10);
    expect(find.text('You win!'), findsOneWidget);
    await shot(t, 'battle_3_win');
    expect(app.save.coins, coins, reason: 'showing results pays nothing');
    await t.tap(find.text('Next'));
    await settle(t);
    final next = await startBattle(t);
    expect(next.setup.level.id, 'w1_l02');
    expect(next.setup.tutorial, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('pause stops time; resume and restart work', (t) async {
    await pumpApp(t, location: Routes.battle('w3_l06'), save: midGameSave());
    final g = await startBattle(t);
    await play(t, 1);
    await shot(t, 'battle_4_bay');
    await t.tap(find.bySemanticsLabel('Pause'));
    await settle(t, rounds: 2);
    expect(find.text('Snack break!'), findsOneWidget);
    await shot(t, 'battle_5_pause');
    expect(g.paused, isTrue);
    final x = [for (final e in g.battle.enemies) e.x];
    await play(t, 1);
    expect([for (final e in g.battle.enemies) e.x], x);
    await t.tap(find.text('Keep playing'));
    await play(t, .3);
    expect(g.paused, isFalse);
    // Leaving the app pauses by itself.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(g.paused, isTrue);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(t, rounds: 2);
    expect(g.paused, isTrue, reason: 'the child resumes when ready');
    await t.tap(find.text('Start again'));
    await settle(t);
    expect(gameOf(t), isNot(same(g)));
    expect((await startBattle(t)).battle.player.health, 100);
  });

  testWidgets('items used in battle leave the saved bag', (t) async {
    final app = await pumpApp(t, location: Routes.battle('w3_l06'), save: midGameSave());
    await startBattle(t);
    await t.tap(find.bySemanticsLabel('Mega Snowball, 4 left'));
    await play(t, .2);
    expect(app.save.quantityOf('mega_snowball'), 3);
    expect((app.saves.data!['inventory'] as Map)['mega_snowball'], 3);
  });

  testWidgets('defeat is kind and costs nothing', (t) async {
    final app = await pumpApp(t, location: Routes.battle('w3_l06'), save: midGameSave());
    final g = await startBattle(t);
    final before = app.save.coins;
    g.battle.lose();
    await play(t, 2.6);
    await settle(t);
    expect(find.text('Good try!'), findsOneWidget);
    await shot(t, 'battle_6_defeat');
    expect(app.save.coins, before);
    await t.tap(find.text('Try again'));
    await settle(t);
    await startBattle(t);
    expect(find.text('Good try!'), findsNothing);
  });

  testWidgets('simple throw needs a single tap', (t) async {
    await pumpApp(t, location: Routes.battle('w1_l03'), save: midGameSave(), settings: const GameSettings(simpleThrow: true));
    final g = await startBattle(t);
    await t.tap(find.text('THROW'));
    await play(t, .4);
    expect(g.battle.stats.throws, 1);
  });

  testWidgets('locked battles redirect to the map', (t) async {
    await pumpApp(t, location: Routes.battle('w4_l05'), save: const SaveData());
    await settle(t);
    expect(find.text('World Map'), findsOneWidget);
  });

  testWidgets('specials show, and tablets and small phones fit', (t) async {
    for (final (name, size) in [('tablet', const Size(1180, 820)), ('small', const Size(568, 320))]) {
      await pumpApp(t, location: Routes.battle('w3_l04'), save: midGameSave(), size: size);
      final g = await startBattle(t);
      g.battle.mana.add(3);
      await play(t, .2);
      await t.tap(find.bySemanticsLabel('Ice Dragon, ready'));
      await play(t, 1.1);
      await shot(t, 'battle_7_$name');
      await play(t, 1);
      expect(g.battle.enemies.every((e) => e.isFrozen), isTrue);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('aim buttons change the throw on every screen shape', (t) async {
    for (final (name, size) in [('phone', const Size(844, 390)), ('small', const Size(568, 320)), ('ipad', const Size(1376, 1032)), ('ipad_upright', const Size(1032, 1376))]) {
      await pumpApp(t, location: Routes.battle('w1_l04'), save: midGameSave(), size: size);
      final g = await startBattle(t);
      await t.tap(find.text('AIM'));
      await play(t, .2);
      final p = g.battle.player;
      final power = p.aimPower, angle = p.aimAngle;
      for (final label in ['More power', 'Higher angle']) {
        final hold = await t.startGesture(t.getCenter(find.bySemanticsLabel(label)));
        await play(t, .4);
        await hold.up();
      }
      await play(t, .1);
      expect(p.aimPower, greaterThan(power + 100));
      expect(p.aimAngle, greaterThan(angle + 8));
      await shot(t, 'aim_$name');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });
}
