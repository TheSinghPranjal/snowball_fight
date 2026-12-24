import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/app/constants/game_constants.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/enemy_archetype.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/special_attack.dart';
import 'package:snowball_fight/features/gameplay/domain/systems/enemy_brain.dart';
import 'package:snowball_fight/features/gameplay/game/components/projectiles/snowball.dart';
import 'package:snowball_fight/features/gameplay/game/components/projectiles/snowball_kind.dart';
import 'package:snowball_fight/features/gameplay/game/hud_state.dart';

import '../helpers/battle_harness.dart';

void main() {
  final campaign = loadCampaign();
  final first = campaign.levelById('w1_l01')!;
  final three = campaign.levelById('w1_l06')!;

  void sleepEnemies(BattleHarness h) {
    // Freezing is a real mechanic and keeps targets still for exact checks.
    for (final e in h.game.battle.enemies) {
      e.freeze(999);
    }
  }

  test('player accelerates, stops, and stays inside the battlefield', () async {
    final h = await BattleHarness.start(first);
    final p = h.game.battle.player;
    final x0 = p.x;
    h.game.setMove(1);
    h.run(1 / 60);
    expect(p.x - x0, lessThan(2), reason: 'no teleporting');
    h.run(.5);
    expect(p.velocityX, closeTo(GameConstants.playerSpeed, 1));
    h.game.setMove(0);
    h.run(.4);
    expect(p.velocityX, 0);
    h.game.setMove(-1);
    h.run(6);
    expect(p.x, h.game.battle.playerMinX);
    expect(p.facing, -1);
    h.game.setMove(1);
    h.run(9);
    expect(p.x, closeTo(h.game.battle.playerMaxX, .01));
  });

  test('solid scenery blocks walking', () async {
    final h = await BattleHarness.start(campaign.levelById('w1_l04')!);
    final fence = h.game.battle.obstacles.single;
    h.game.setMove(1);
    h.run(5);
    final p = h.game.battle.player;
    expect(p.x + p.halfWidth, closeTo(fence.left, .5));
  });

  test('two-step throw: aim, adjust, release, fly, hit once', () async {
    final h = await BattleHarness.start(first);
    sleepEnemies(h);
    final b = h.game.battle, enemy = b.enemies.single;
    h.game.throwSnowball();
    h.run(.3);
    expect(b.stats.throws, 0, reason: 'cannot throw without aiming');
    h.game.beginAim();
    expect(b.player.aiming, isTrue);
    final power = b.player.aimPower;
    h.game.adjustAim(20, -20);
    expect(b.player.aimPower, greaterThan(power));
    h.game.cancelAim();
    final before = enemy.health;
    h.throwAtX(enemy.x);
    h.run(.15);
    final ball = b.projectiles.pool.singleWhere((s) => s.live);
    expect(enemy.health, before, reason: 'damage waits for the impact');
    final y0 = ball.y;
    h.run(.3);
    expect(ball.y, lessThan(y0), reason: 'the arc rises first');
    expect(h.runUntil(() => enemy.health < before), isTrue);
    h.run(1);
    expect(before - enemy.health, closeTo(20, .01), reason: 'one ball, one hit');
    expect(b.stats.hits, 1);
    expect(b.stats.accuracy, 1);
    expect(b.projectiles.pool.where((s) => s.live), isEmpty);
  });

  test('the snowball lands where the aim guide points', () async {
    final h = await BattleHarness.start(first);
    sleepEnemies(h);
    final b = h.game.battle;
    h.game.beginAim();
    b.player
      ..aimAngle = 50
      ..aimPower = 700;
    h.run(1 / 60);
    final promised = b.aimGuide.landingX;
    h.game.throwSnowball();
    h.run(.15);
    final ball = b.projectiles.pool.singleWhere((s) => s.live);
    h.runUntil(() => !ball.live);
    expect(ball.x, closeTo(promised, 4));
  });

  test('scenery stops snowballs', () async {
    final h = await BattleHarness.start(campaign.levelById('w1_l04')!);
    sleepEnemies(h);
    final b = h.game.battle;
    h.game.beginAim();
    b.player
      ..aimAngle = 12
      ..aimPower = 800;
    h.game.throwSnowball();
    h.run(.12);
    final ball = b.projectiles.pool.singleWhere((s) => s.live);
    h.runUntil(() => !ball.live);
    expect(ball.x, lessThan(b.obstacles.single.right));
    expect(b.stats.hits, 0);
  });

  test('physics gives the same result at 30, 60 and 120 FPS', () async {
    final landings = <double>[];
    for (final fps in [30, 60, 120]) {
      final h = await BattleHarness.start(first);
      sleepEnemies(h);
      final b = h.game.battle;
      h.game.beginAim();
      b.player.aimPower = 620;
      h.game.throwSnowball();
      h.run(.2, dt: 1 / fps);
      final ball = b.projectiles.pool.singleWhere((s) => s.live);
      for (var i = 0; i < fps * 4 && ball.live; i++) {
        h.game.update(1 / fps);
      }
      landings.add(ball.x);
    }
    expect(landings[0], closeTo(landings[1], .01));
    expect(landings[2], closeTo(landings[1], .01));
  });

  test('dodging avoids a snowball, has a cooldown and earns mana', () async {
    final h = await BattleHarness.start(first);
    final b = h.game.battle;
    void incoming() => b.combat.enemyThrow(b.enemies.single, ReleaseThrow(AttackPattern.lob, b.player.x, 1.2));
    sleepEnemies(h);
    incoming();
    h.run(1.6);
    expect(b.player.health, lessThan(100), reason: 'standing still gets hit');
    h.run(1);
    final health = b.player.health, mana = b.mana.mana;
    incoming();
    h.run(1.0);
    h.game.dodge(-1);
    expect(b.player.isDodging, isTrue);
    h.run(.4);
    expect(b.player.health, health);
    expect(b.stats.dodges, 1);
    expect(b.mana.mana, greaterThan(mana));
    final x = b.player.x;
    h.game.dodge(1);
    expect(b.player.isDodging, isFalse, reason: 'cooling down');
    expect(b.player.x, x);
    h.run(GameConstants.dodgeCooldown);
    h.game.dodge(1);
    expect(b.player.isDodging, isTrue);
  });

  test('Aurora hits everyone; damage waits for the impact', () async {
    final h = await BattleHarness.start(three, specials: SpecialAttackType.values.toSet());
    final b = h.game.battle;
    expect(h.game.castSpecial(SpecialAttackType.aurora), isFalse);
    b.mana.add(1);
    final before = [for (final e in b.enemies) e.health];
    expect(h.game.castSpecial(SpecialAttackType.aurora), isTrue);
    h.run(.5);
    expect([for (final e in b.enemies) e.health], before);
    h.run(2);
    for (final (i, e) in b.enemies.indexed) {
      expect(before[i] - e.health, closeTo(SpecialAttackTuning.auroraDamage, .01));
    }
    expect(b.mana.level, 0);
  });

  test('Ice Dragon freezes everyone for 8 seconds, then thaws', () async {
    final h = await BattleHarness.start(three, specials: SpecialAttackType.values.toSet());
    final b = h.game.battle;
    b.mana.add(2);
    h.game.castSpecial(SpecialAttackType.iceDragon);
    expect(h.runUntil(() => b.enemies.every((e) => e.isFrozen)), isTrue);
    final at = [for (final e in b.enemies) e.x];
    h.run(7.8);
    expect(b.enemies.every((e) => e.isFrozen), isTrue);
    expect([for (final e in b.enemies) e.x], at);
    expect(b.projectiles.pool.where((s) => s.live && s.team == Team.enemy), isEmpty);
    h.run(.5);
    expect(b.enemies.any((e) => e.isFrozen), isFalse);
  });

  test('Icicle Storm does double damage and spoils aim for 10 seconds', () async {
    final boss = campaign.levelById('w1_boss')!;
    final h = await BattleHarness.start(boss, specials: SpecialAttackType.values.toSet());
    final b = h.game.battle, e = b.enemies.single;
    b.mana.add(3);
    final before = e.health;
    h.game.castSpecial(SpecialAttackType.icicleStorm);
    expect(h.runUntil(() => e.confuseTime > 0), isTrue);
    expect(before - e.health, closeTo(SpecialAttackTuning.standardDamage * 2, .01));
    h.run(9.8);
    expect(e.confuseTime, greaterThan(0));
    h.run(.4);
    expect(e.confuseTime, lessThanOrEqualTo(0));
  });

  test('items: effects apply, stock drops, and misuse is refused', () async {
    final h = await BattleHarness.start(three, items: {
      'mega_snowball': 2, 'health_cocoa': 1, 'winter_shield': 1, 'snowball_pack': 1, 'ice_guard': 1,
    });
    sleepEnemies(h);
    final b = h.game.battle;
    expect(h.game.useItem('health_cocoa'), isFalse, reason: 'already healthy');
    b.player.health = 50;
    expect(h.game.useItem('health_cocoa'), isTrue);
    expect(b.player.health, 90);
    expect(h.game.useItem('health_cocoa'), isFalse, reason: 'none left');
    expect(h.game.useItem('rapid_snowball'), isFalse, reason: 'not in the bag');

    h.game.useItem('mega_snowball');
    h.throwAtX(b.enemies.first.x);
    h.run(.15);
    expect(b.projectiles.pool.singleWhere((s) => s.live).kind, SnowballKind.mega);
    h.run(2);

    h.game.useItem('snowball_pack');
    h.throwAtX(700);
    h.run(.15);
    expect(b.projectiles.pool.where((s) => s.live), hasLength(3));
    expect(b.stats.throws, 2, reason: 'three balls, one throw');
    h.run(2);

    h.game.useItem('winter_shield');
    final health = b.player.health;
    b.combat.enemyThrow(b.enemies.first, ReleaseThrow(AttackPattern.lob, b.player.x, 1.2));
    h.run(1.5);
    expect(health - b.player.health, closeTo(b.enemies.first.archetype.damage * .5, .01));

    h.game.useItem('ice_guard');
    b.combat.enemyThrow(b.enemies.first, ReleaseThrow(AttackPattern.chill, b.player.x, 1.2));
    h.run(1.5);
    expect(b.player.isChilled, isFalse);
    expect(h.used, ['health_cocoa', 'mega_snowball', 'snowball_pack', 'winter_shield', 'ice_guard']);
  });

  test('winning reports once, at once, then ends after the celebration', () async {
    final h = await BattleHarness.start(first);
    sleepEnemies(h);
    final e = h.game.battle.enemies.single;
    h.game.battle.combat.damageEnemy(e, 999);
    expect(h.decided, hasLength(1));
    expect(h.decided.single.won, isTrue);
    expect(h.ended, isEmpty);
    h.run(5);
    expect(h.ended, hasLength(1));
    expect(h.game.hud.value.phase, BattlePhase.won);
    h.game.beginAim();
    expect(h.game.battle.player.aiming, isFalse);
  });

  test('losing works and nothing more can hurt the player', () async {
    final h = await BattleHarness.start(first);
    sleepEnemies(h);
    final b = h.game.battle;
    b.player.health = 1;
    b.combat.enemyThrow(b.enemies.single, ReleaseThrow(AttackPattern.volley, b.player.x, 1.2));
    h.run(6);
    expect(h.decided.single.won, isFalse);
    expect(h.decided.single.stars, 0);
    expect(h.ended, hasLength(1));
  });

  test('tutorial: enemies wait, cannot win, and each step advances', () async {
    final h = await BattleHarness.start(first, tutorial: true);
    final b = h.game.battle;
    h.run(8);
    expect(b.player.health, 100);
    expect(b.tutorial.step, TutorialStep.move);
    h.game.setMove(1);
    h.game.setMove(0);
    expect(b.tutorial.step, TutorialStep.aim);
    h.game.beginAim();
    expect(b.tutorial.step, TutorialStep.adjust);
    h.game.adjustAim(30, -30);
    expect(b.tutorial.step, TutorialStep.throwIt);
    h.game.cancelAim();
    h.throwAtX(b.enemies.single.x);
    expect(h.runUntil(() => b.tutorial.step == TutorialStep.dodge), isTrue);
    h.run(60);
    expect(b.player.isDefeated, isFalse);
    h.game.dodge(-1);
    expect(b.tutorial.step, TutorialStep.done);
  });

  test('simple throw hits what was tapped', () async {
    final h = await BattleHarness.start(three, simpleThrow: true);
    sleepEnemies(h);
    final b = h.game.battle;
    for (final e in b.enemies) {
      final before = e.health;
      final cam = h.game.camera;
      final zoom = cam.viewfinder.zoom, left = cam.visibleWorldRect.left;
      h.game.throwAt(Offset((e.x - left) * zoom, 460));
      expect(h.runUntil(() => e.health < before, limit: 3), isTrue, reason: '${e.x}');
      h.run(1);
    }
  });

  test('pool is reused over a long session', () async {
    final h = await BattleHarness.start(campaign.levelById('w4_l10')!);
    final b = h.game.battle;
    b.player.health = 1e9;
    for (var i = 0; i < 120; i++) {
      h.throwAtX(620);
      h.run(1.5);
    }
    expect(b.projectiles.pool.length, lessThanOrEqualTo(24));
    expect(b.children.length, lessThan(70), reason: 'effects clean up');
  });
}
