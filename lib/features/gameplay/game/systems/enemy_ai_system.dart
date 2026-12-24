import '../../domain/systems/enemy_brain.dart';
import '../components/fighters/enemy.dart';
import '../components/projectiles/snowball.dart';
import '../world/battle_world.dart';

/// Feeds each enemy brain what it can see and carries out its decisions.
class EnemyAiSystem {
  EnemyAiSystem(this._battle);

  final BattleWorld _battle;

  void update(double dt) {
    final enemies = _battle.enemies;
    var windingUp = 0;
    for (final e in enemies) {
      if (!e.isDefeated && !e.isFrozen && e.brain.isWindingUp) windingUp++;
    }
    for (final e in enemies) {
      if (e.isDefeated || e.isFrozen) continue;
      final wasWindingUp = e.brain.isWindingUp;
      final action = e.brain.update(
        dt * e.tempo,
        _perceive(e, mayAttack: windingUp < _battle.setup.level.maxAttackers),
      );
      if (!wasWindingUp && e.brain.isWindingUp) windingUp++;
      if (action == null) continue;
      e.perform(action);
      if (action is ReleaseThrow) _coordinate(e);
    }
  }

  /// When several may attack, a team-mate follows up a throw a beat later.
  void _coordinate(Enemy thrower) {
    if (_battle.setup.level.maxAttackers < 2) return;
    for (final mate in _battle.activeEnemies) {
      if (mate != thrower && mate.archetype.powerVariance > 0.12) {
        mate.brain.hurry();
        return;
      }
    }
  }

  EnemyPerception _perceive(Enemy e, {required bool mayAttack}) {
    Snowball? threat;
    var threatTime = double.infinity;
    for (final ball in _battle.projectiles.pool) {
      if (!ball.live || ball.team != Team.player) continue;
      final t = ball.timeToLanding / ball.kind.speed;
      final near = (ball.landingX - e.x).abs() < e.width + 70;
      if (near && t < threatTime) {
        threat = ball;
        threatTime = t;
      }
    }
    return EnemyPerception(
      selfX: e.x,
      minX: e.minX,
      maxX: e.maxX,
      playerX: _battle.player.x,
      playerVelocityX: _battle.player.velocityX,
      mayAttack: mayAttack,
      healthFraction: e.healthFraction,
      threatId: threat?.id,
      threatImpactX: threat?.landingX ?? 0,
      threatTime: threatTime,
    );
  }
}
