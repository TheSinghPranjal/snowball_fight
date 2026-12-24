import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/battle_result.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/level_config.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/special_attack.dart';
import 'package:snowball_fight/features/gameplay/domain/systems/enemy_brain.dart';
import 'package:snowball_fight/features/gameplay/domain/systems/mana_system.dart';
import 'package:snowball_fight/features/gameplay/domain/systems/reward_system.dart';
import 'package:snowball_fight/features/missions/mission_catalog.dart';

import '../helpers/battle_harness.dart';

EnemyPerception look({int? threat, double time = 9, bool mayAttack = true, double health = 1}) =>
    EnemyPerception(
      selfX: 1000, minX: 900, maxX: 1100, playerX: 240, playerVelocityX: 0,
      mayAttack: mayAttack, healthFraction: health,
      threatId: threat, threatImpactX: 1010, threatTime: time,
    );

void main() {
  final campaign = loadCampaign();

  group('campaign', () {
    test('has four regions, ten battles and a champion each', () {
      expect(campaign.regions, hasLength(4));
      expect(campaign.levels, hasLength(44));
      expect(campaign.levels.map((l) => l.id).toSet(), hasLength(44));
      for (final r in campaign.regions) {
        expect(r.levels.where((l) => !l.isChampion), hasLength(10));
        expect(r.levels.last.isChampion, isTrue);
        expect(
          r.levels.last.enemies.any((e) => campaign.archetypes[e.type]!.isBoss),
          isTrue,
        );
      }
    });

    test('levels unlock one at a time, without replays', () {
      final done = <String>{};
      for (final (i, level) in campaign.levels.indexed) {
        expect(campaign.isUnlocked(level, done), isTrue);
        if (i + 1 < campaign.levels.length) {
          expect(campaign.isUnlocked(campaign.levels[i + 1], done), isFalse);
        }
        done.add(level.id);
      }
    });

    test('scenery never overlaps the player start or an enemy', () {
      for (final l in campaign.levels) {
        for (final o in l.objects) {
          expect((o.x - l.playerStartX).abs(), greaterThan(150), reason: l.id);
          for (final e in l.enemies) {
            expect((o.x - e.x).abs(), greaterThan(90), reason: '${l.id} ${e.type}');
          }
        }
      }
    });
  });

  group('mana', () {
    test('specials need the level, the unlock and no cooldown', () {
      final m = ManaSystem(unlocked: {SpecialAttackType.aurora});
      expect(m.trySpend(SpecialAttackType.aurora), isFalse);
      for (var i = 0; i < 6; i++) {
        m.add(ManaSystem.perHit);
      }
      expect(m.level, 2);
      expect(m.trySpend(SpecialAttackType.iceDragon), isFalse);
      expect(m.trySpend(SpecialAttackType.aurora), isTrue);
      expect(m.level, 1);
      expect(m.trySpend(SpecialAttackType.aurora), isFalse, reason: 'cooldown');
      m.update(SpecialAttackTuning.cooldownSeconds);
      expect(m.trySpend(SpecialAttackType.aurora), isTrue);
    });

    test('three hits fill one level and mana is capped', () {
      final m = ManaSystem(unlocked: {});
      for (var i = 0; i < 3; i++) {
        m.add(ManaSystem.perHit);
      }
      expect(m.level, 1);
      m.add(99);
      expect(m.mana, ManaSystem.maxMana);
    });
  });

  group('rewards', () {
    const c = StarCriteria(healthFraction: .5, accuracy: .4);
    int stars(bool won, double h, double a) =>
        RewardSystem.stars(won: won, healthFraction: h, accuracy: a, criteria: c);

    test('stars follow the configured criteria', () {
      expect(stars(false, 1, 1), 0);
      expect(stars(true, .1, .1), 1);
      expect(stars(true, .5, .1), 2);
      expect(stars(true, .1, .4), 2);
      expect(stars(true, 1, 1), 3);
    });

    test('replays pay less, only new stars pay, and losing is free', () {
      final level = campaign.levels.first;
      BattleResult result({bool won = true, int stars = 3}) => BattleResult(
        sessionId: 's', levelId: level.id, won: won, healthFraction: 1,
        stats: BattleStats(), stars: stars);
      final first = RewardSystem.coins(level: level, result: result(), previousStars: 0);
      final again = RewardSystem.coins(level: level, result: result(), previousStars: 3);
      expect(first.total, level.coinReward + 30);
      expect(again.starBonus, 0);
      expect(again.total, lessThan(level.coinReward));
      expect(RewardSystem.coins(level: level, result: result(won: false, stars: 0), previousStars: 0).total, 0);
    });
  });

  group('enemy brain', () {
    final fox = campaign.archetypes['fox']!;

    test('cycles through the attack states and always telegraphs', () {
      final brain = EnemyBrain(archetype: fox, random: math.Random(3));
      final seen = <EnemyState>{};
      var windUp = 0.0, throws = 0;
      for (var t = 0.0; t < 60; t += 1 / 60) {
        final a = brain.update(1 / 60, look());
        seen.add(brain.state);
        if (brain.isWindingUp) windUp += 1 / 60;
        if (a is ReleaseThrow) {
          throws++;
          expect(windUp, greaterThan(1), reason: 'players need time to react');
          expect(a.flightTime, greaterThanOrEqualTo(EnemyBrain.minFlightTime));
          windUp = 0;
        }
      }
      expect(throws, greaterThan(5));
      expect(seen, containsAll([EnemyState.idle, EnemyState.observe, EnemyState.prepare, EnemyState.aim, EnemyState.throwing, EnemyState.recover, EnemyState.move]));
    });

    test('never winds up while team-mates hold the attack slots', () {
      final brain = EnemyBrain(archetype: fox, random: math.Random(4));
      for (var t = 0.0; t < 30; t += 1 / 60) {
        brain.update(1 / 60, look(mayAttack: false));
        expect(brain.isWindingUp, isFalse);
      }
    });

    test('dodge odds match the config: one decision per snowball', () {
      var dodges = 0;
      for (var i = 0; i < 2000; i++) {
        final brain = EnemyBrain(archetype: fox, random: math.Random(i));
        for (var k = 0; k < 20; k++) {
          if (brain.update(1 / 60, look(threat: 1, time: .4)) is StartDodge) dodges++;
        }
      }
      expect(dodges / 2000, closeTo(fox.dodgeChance, .04));
    });

    test('defeated enemies do nothing', () {
      final brain = EnemyBrain(archetype: fox, random: math.Random(1))..defeat();
      for (var i = 0; i < 600; i++) {
        expect(brain.update(1 / 60, look(threat: i)), isNull);
      }
      brain.celebrate();
      expect(brain.state, EnemyState.defeated);
    });
  });

  test('daily missions are stable for a day and vary between days', () {
    expect(MissionCatalog.forDay('2026-12-24'), MissionCatalog.forDay('2026-12-24'));
    final sets = {
      for (var d = 1; d < 20; d++)
        MissionCatalog.forDay('2026-12-$d').map((m) => m.id).join(),
    };
    expect(sets.length, greaterThan(5));
  });
}
