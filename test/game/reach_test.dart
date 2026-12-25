import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/app/constants/game_constants.dart';
import 'package:snowball_fight/features/gameplay/domain/systems/ballistics.dart';

import '../helpers/battle_harness.dart';

/// Nobody may get stuck: wherever Pip can stand, some throw must reach every
/// opponent, and the on-screen buttons alone must be enough to win.
void main() {
  final campaign = loadCampaign();

  bool reaches(BattleHarness h, double x, double enemyX, double feetY, double tall) {
    final from = (x: x + 24, y: GameConstants.groundY - GameConstants.throwHeight);
    for (var angle = GameConstants.minThrowAngle; angle <= GameConstants.maxThrowAngle; angle += 3) {
      for (var power = GameConstants.minThrowPower; power <= GameConstants.maxThrowPower; power += 10) {
        final v = Ballistics.velocityFrom(angleDegrees: angle, power: power, facing: 1);
        for (var t = 0.0; t < 3; t += 1 / 60) {
          final p = Ballistics.positionAt(from, v, t);
          if (p.y > GameConstants.groundY || h.game.battle.movement.isInsideSolid(p.x, p.y)) break;
          if ((p.x - enemyX).abs() < 30 && p.y < feetY - 5 && p.y > feetY - tall) return true;
        }
      }
    }
    return false;
  }

  for (final region in campaign.regions) {
    test('${region.name}: every opponent is in range from everywhere', () async {
      for (final level in region.levels) {
        final h = await BattleHarness.start(level, campaign: campaign);
        final b = h.game.battle;
        for (var x = b.playerMinX; x <= b.playerMaxX; x += 45) {
          if (b.obstacles.any((o) => x + 37 > o.left && x - 37 < o.right)) continue;
          for (final e in b.enemies) {
            for (final at in [e.minX, e.maxX]) {
              expect(reaches(h, x, at, e.y, e.height), isTrue, reason: '${level.id}: from $x to $at');
            }
          }
        }
        h.dispose();
      }
    });

    test('${region.name}: can be won with the + and - buttons', () async {
      for (final level in region.levels) {
        var won = false;
        for (var seed = 1; seed <= 6 && !won; seed++) {
          final h = await BattleHarness.start(level, campaign: campaign, seed: seed);
          final g = h.game, p = g.battle.player;
          h.runUntil(() {
            final foe = g.battle.activeEnemies.firstOrNull;
            if (foe == null || !g.battle.isPlaying) return h.decided.isNotEmpty;
            if (!p.aiming) {
              g.beginAim();
              return false;
            }
            final want = Ballistics.comfortableThrow(p.handPosition, (x: foe.x, y: foe.y - foe.height / 2));
            final dp = want.power - p.aimPower, da = want.angle - p.aimAngle;
            p
              ..powerInput = dp.abs() < 8 ? 0 : dp.sign.toInt()
              ..angleInput = da.abs() < 1 ? 0 : da.sign.toInt();
            if (dp.abs() < 8 && da.abs() < 1) g.throwSnowball();
            return false;
          }, limit: 150);
          won = h.decided.isNotEmpty && h.decided.single.won;
          h.dispose();
        }
        expect(won, isTrue, reason: level.id);
      }
    });
  }

  test('a fence can be hopped instead of blocking the way', () async {
    final h = await BattleHarness.start(campaign.levelById('w1_l04')!, campaign: campaign);
    final p = h.game.battle.player, fence = h.game.battle.obstacles.first;
    h.game.setMove(1);
    h.run(3);
    h.game.setMove(0);
    h.run(.3);
    expect(p.x, lessThan(fence.left));
    expect(p.hopDirection, 1);
    h.game.dodge(1);
    h.run(.25);
    expect(p.y, lessThan(GameConstants.groundY - 80));
    h.run(.5);
    expect(p.x, greaterThan(fence.right));
    expect(p.y, GameConstants.groundY);
    h.dispose();
  });

  test('no level has cover that keeps Pip from walking on', () async {
    for (final level in campaign.levels) {
      final h = await BattleHarness.start(level, campaign: campaign);
      final b = h.game.battle, p = b.player;
      final ahead = b.obstacles.where((o) => o.right + p.halfWidth + 6 < b.playerMaxX);
      h.game.setMove(1);
      h.runUntil(() {
        // Kept healthy: this checks the path, not the fight.
        p.health = p.maxHealth;
        if (p.hopDirection == 1) h.game.dodge(1);
        return !b.isPlaying || p.x >= b.playerMaxX - 1;
      }, limit: 40);
      for (final o in ahead) {
        expect(p.x, greaterThan(o.right), reason: '${level.id}: stuck at ${o.type.name}');
      }
      h.dispose();
    }
  });
}
