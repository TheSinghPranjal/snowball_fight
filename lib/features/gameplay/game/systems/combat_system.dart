import 'dart:math' as math;
import 'dart:ui';

import '../../../../app/constants/game_constants.dart';
import '../../../../core/audio/game_audio.dart';
import '../../domain/entities/battle_result.dart';
import '../../domain/entities/enemy_archetype.dart';
import '../../domain/entities/game_item.dart';
import '../../domain/systems/ballistics.dart';
import '../../domain/systems/enemy_brain.dart';
import '../../domain/systems/mana_system.dart';
import '../animation/fighter_anim.dart';
import '../battle_setup.dart';
import '../components/collectibles/bonus_coin.dart';
import '../components/effects/floating_text.dart';
import '../components/environment/obstacle.dart';
import '../components/fighters/enemy.dart';
import '../components/fighters/fighter.dart';
import '../components/projectiles/snowball.dart';
import '../components/projectiles/snowball_kind.dart';
import '../world/battle_world.dart';

/// Launches throws and resolves every hit: damage, mana, stats and feedback.
class CombatSystem {
  CombatSystem(this._battle, this._callbacks, this._random);

  static const double playerBaseDamage = 20;
  static const double longThrowDistance = 850;

  final BattleWorld _battle;
  final BattleCallbacks _callbacks;
  final math.Random _random;
  final BattleStats stats = BattleStats();

  /// Throws that already scored, so three-ball throws count as one hit.
  final Set<int> _scoredThrows = {};

  static const _cheers = ['Poof!', 'Bonk!', 'Splat!', 'Floof!', 'Boop!'];

  // ---- Throwing ------------------------------------------------------------

  void playerThrow(Vec from, Vec velocity) {
    final load = _battle.inventory.takeForThrow();
    final id = _battle.projectiles.nextThrowId();
    stats.throws++;
    for (var i = 0; i < load.count; i++) {
      final spread = 1 + (i - (load.count - 1) / 2) * 0.09;
      _battle.projectiles.launch(
        from: from,
        velocity: (x: velocity.x * spread, y: velocity.y),
        kind: load.kind,
        team: Team.player,
        damage: playerBaseDamage * _battle.setup.difficulty.playerDamage,
        throwId: id,
      );
    }
    _callbacks.audio.play(Sfx.throwBall);
    _callbacks.onHaptic?.call(HapticKind.light);
    _battle.tutorial.onThrow();
  }

  void enemyThrow(Enemy enemy, ReleaseThrow plan) {
    final from = (x: enemy.handX, y: enemy.handY);
    final id = _battle.projectiles.nextThrowId();
    final damage =
        enemy.archetype.damage * _battle.setup.difficulty.enemyDamage;

    void toss(Vec origin, double targetX, double flight, SnowballKind kind) {
      _battle.projectiles.launch(
        from: origin,
        velocity: Ballistics.solveForTime(
          origin,
          // Aim at the body, so the arc comes down on the player.
          (x: targetX, y: GameConstants.groundY - 45),
          flight,
        ),
        kind: kind,
        team: Team.enemy,
        damage: damage,
        throwId: id,
      );
    }

    switch (plan.pattern) {
      case AttackPattern.lob:
        toss(from, plan.targetX, plan.flightTime, SnowballKind.normal);
      case AttackPattern.chill:
        toss(from, plan.targetX, plan.flightTime, SnowballKind.chill);
      case AttackPattern.volley:
        // Gaps between the three landing spots always fit the player.
        for (var i = -1; i <= 1; i++) {
          toss(
            from,
            plan.targetX + i * 195,
            plan.flightTime + 0.12 * (i + 1),
            SnowballKind.normal,
          );
        }
      case AttackPattern.rain:
        for (var i = -2; i <= 2; i++) {
          final x = plan.targetX + i * 185;
          if (x < 20 || x > _battle.playerMaxX + 80) continue;
          toss((x: x, y: -260 - (i + 2) * 70), x, 1.6 + (i + 2) * 0.1, SnowballKind.normal);
        }
    }
    _callbacks.audio.play(Sfx.throwBall, volume: 0.5);
  }

  // ---- Impacts -------------------------------------------------------------

  void onGroundHit(Snowball ball) {
    _finish(ball);
    _creditDodge(ball);
  }

  void onObstacleHit(Snowball ball, Obstacle obstacle) {
    _finish(ball);
    if (obstacle.bump() && ball.team == Team.player) {
      stats.bonusCoins += BonusCoin.value;
      _battle.add(BonusCoin(obstacle.x, obstacle.top));
      _callbacks.audio.play(Sfx.coin);
      _say('+${BonusCoin.value}', obstacle.x, obstacle.top - 40, const Color(0xFFFFE28A));
    }
  }

  void onFighterHit(Snowball ball, Fighter target) {
    _finish(ball);
    if (!_battle.isPlaying) return;
    if (target is Enemy) {
      _enemyHitBy(ball, target);
    } else {
      _playerHitBy(ball);
    }
  }

  void _finish(Snowball ball) {
    ball.retire();
    _battle.particles.puff(
      ball.x,
      ball.y,
      count: ball.kind == SnowballKind.mega ? 24 : 12,
      power: ball.kind.radius / 18,
      colourful: ball.kind == SnowballKind.rainbow,
    );
    _callbacks.audio.play(Sfx.impact, volume: 0.7);
  }

  void _enemyHitBy(Snowball ball, Enemy enemy) {
    if (_scoredThrows.add(ball.throwId)) {
      stats.hits++;
      if ((enemy.x - ball.origin.x).abs() >= longThrowDistance) stats.longHits++;
      _battle.mana.add(ManaSystem.perHit);
    }
    if (ball.kind == SnowballKind.sticky) {
      final sticky = ItemCatalog.byId('sticky_snowball')!;
      enemy.slow(sticky.power, sticky.duration);
    }
    final blocked = enemy.shieldTime > 0;
    damageEnemy(
      enemy,
      ball.damage * (blocked ? 0.35 : 1),
      word: blocked ? 'Blocked!' : null,
    );
    if (ball.kind.splashRadius > 0) {
      for (final other in _battle.activeEnemies.toList()) {
        if (other != enemy && (other.x - ball.x).abs() < ball.kind.splashRadius) {
          damageEnemy(other, ball.damage * 0.6);
        }
      }
    }
    _battle.tutorial.onEnemyHit();
  }

  /// Applies damage and a friendly reaction. Also used by special attacks.
  void damageEnemy(Enemy enemy, double amount, {String? word}) {
    if (enemy.isDefeated || !_battle.isPlaying) return;
    enemy
      ..health = math.max(0, enemy.health - amount)
      ..flash();
    _say(
      word ?? _cheers[_random.nextInt(_cheers.length)],
      enemy.x,
      enemy.y - enemy.height - 34,
    );
    _callbacks.onHaptic?.call(HapticKind.light);
    if (enemy.health <= 0) {
      enemy.knockOut();
      _battle.checkVictory();
      return;
    }
    // Bosses keep their rhythm; everyone else loses their wind-up.
    if (!enemy.archetype.isBoss) enemy.brain.interrupt();
    enemy.playOnce(amount > 30 ? FighterAnim.slip : FighterAnim.hit);
  }

  void _playerHitBy(Snowball ball) {
    final player = _battle.player;
    stats.hitsTaken++;
    final shield = player.shieldTime > 0 ? player.shieldFactor : 1.0;
    final damage = ball.damage * shield * _battle.inventory.damageTakenFactor;
    // The tutorial teaches; it cannot be lost.
    final floor = _battle.tutorial.isActive ? 30.0 : 0.0;
    player
      ..health = math.max(math.min(player.health, floor), player.health - damage)
      ..flash()
      ..stumble(slip: ball.kind != SnowballKind.chill && _random.nextDouble() < 0.22);
    _battle.mana.add(ManaSystem.perHitTaken);
    var word = shield < 1 ? 'Shielded!' : 'Oof!';
    if (ball.kind == SnowballKind.chill) {
      word = player.chill(2.5) ? 'Brrr!' : 'Cosy!';
    }
    _say(word, player.x, player.y - player.height - 34);
    _callbacks.audio.play(Sfx.hurt, volume: 0.7);
    _callbacks.onHaptic?.call(HapticKind.medium);
    if (player.isDefeated) {
      player.playOnce(FighterAnim.defeat);
      _battle.lose();
    }
  }

  /// A dodge counts when a snowball lands close to someone who just dodged.
  void _creditDodge(Snowball ball) {
    final player = _battle.player;
    if (ball.team != Team.enemy ||
        !_battle.isPlaying ||
        !player.dodgedRecently ||
        (ball.x - player.x).abs() > GameConstants.dodgeDistance + 70) {
      return;
    }
    if (!_scoredThrows.add(ball.throwId)) return;
    stats.dodges++;
    _battle.mana.add(ManaSystem.perDodge);
    _say('Dodged!', player.x, player.y - player.height - 34, const Color(0xFFA8E6CF));
  }

  void _say(String text, double x, double y, [Color color = const Color(0xFFFFFDF5)]) =>
      _battle.add(FloatingText(text, x, y, color: color));
}
