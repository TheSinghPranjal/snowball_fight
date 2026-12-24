import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../app/constants/game_constants.dart';
import '../../../domain/entities/enemy_archetype.dart';
import '../../../domain/entities/special_attack.dart';
import '../../../domain/systems/enemy_brain.dart';
import '../../animation/fighter_anim.dart';
import '../../game_assets.dart';
import '../projectiles/snowball.dart';
import 'fighter.dart';

/// An opponent's body. All decisions come from its [brain], which the
/// EnemyAiSystem ticks; this class only carries them out.
class Enemy extends Fighter {
  Enemy({
    required this.archetype,
    required this.brain,
    required this.minX,
    required this.maxX,
    required double healthScale,
    required double x,
    required double elevation,
  }) : super(
         team: Team.enemy,
         spriteId: archetype.sprite,
         maxHealth: archetype.maxHealth * healthScale,
         bodyScale: archetype.scale,
         facing: -1,
         position: Vector2(x, GameConstants.groundY - elevation),
       );

  final EnemyArchetype archetype;
  final EnemyBrain brain;

  /// The stretch of snow (or platform) this enemy roams.
  final double minX;
  final double maxX;

  double freezeTime = 0;
  double confuseTime = 0;
  double _slowTime = 0;
  double _slowFactor = 1;
  double shieldTime = 0;
  int _dodgeDirection = 0;

  bool get isFrozen => freezeTime > 0;

  /// Slowed enemies also think more slowly.
  double get tempo => _slowTime > 0 ? _slowFactor : 1;

  void freeze(double seconds) {
    freezeTime = seconds;
    velocityX = 0;
  }

  void confuse(double seconds) {
    confuseTime = seconds;
    brain.confusion = SpecialAttackTuning.confuseErrorMultiplier;
  }

  void slow(double factor, double seconds) {
    _slowFactor = factor;
    _slowTime = seconds;
  }

  void perform(EnemyAction action) {
    switch (action) {
      case StartPrepare():
        turnTo(-1);
        playOnce(FighterAnim.prepare);
      case ReleaseThrow():
        playOnce(FighterAnim.throwing);
        game.battle.combat.enemyThrow(this, action);
      case StartDodge(:final direction):
        _dodgeDirection = direction;
        playOnce(
          direction == facing
              ? FighterAnim.dodgeForward
              : FighterAnim.dodgeBack,
        );
        game.battle.particles.puff(x, y, count: 6, power: 0.5);
      case RaiseShield():
        shieldTime = 0.8;
    }
  }

  void knockOut() {
    health = 0;
    freezeTime = 0;
    shieldTime = 0;
    velocityX = 0;
    brain.defeat();
    playOnce(FighterAnim.defeat);
  }

  @override
  void update(double dt) {
    if (isFrozen) {
      // Movement, thinking and animation all stop under the ice coating.
      freezeTime -= dt;
      if (freezeTime <= 0) game.battle.particles.puff(x, y - 60, count: 14);
      return;
    }
    shieldTime = math.max(0, shieldTime - dt);
    _slowTime = math.max(0, _slowTime - dt);
    if (confuseTime > 0) {
      confuseTime -= dt;
      if (confuseTime <= 0) brain.confusion = 1;
    }
    if (!isDefeated) _move(dt);
    advanceAnimation(dt * tempo);
  }

  void _move(double dt) {
    final state = brain.state;
    var target = 0.0;
    if (state == EnemyState.move && game.battle.isPlaying) {
      final gap = brain.moveTarget - x;
      if (gap.abs() > 4) target = gap.sign * archetype.moveSpeed * tempo;
    } else if (state == EnemyState.dodge) {
      target = _dodgeDirection * 300 * tempo;
    }
    final gap = target - velocityX;
    velocityX += gap.sign * math.min(gap.abs(), 1600 * dt);
    x = game.battle.movement.resolve(
      fromX: x,
      toX: x + velocityX * dt,
      halfWidth: halfWidth,
      minX: minX,
      maxX: maxX,
      elevation: GameConstants.groundY - y,
    );
    final walking = state == EnemyState.move && velocityX.abs() > 12;
    if (walking) {
      turnTo(velocityX.sign.toInt());
    } else if (state != EnemyState.dodge) {
      turnTo(-1);
    }
    baseAnim = switch (state) {
      EnemyState.celebrate => FighterAnim.celebrate,
      EnemyState.prepare || EnemyState.aim => FighterAnim.aim,
      _ when walking => FighterAnim.walk,
      _ when confuseTime > 0 => FighterAnim.confused,
      _ => FighterAnim.idle,
    };
  }

  static final Paint _alert = Paint()..color = const Color(0xFFFF9F91);
  static final Paint _alertInk = Paint()
    ..color = const Color(0xFF354B66)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;

  @override
  void renderOverlay(Canvas canvas) {
    if (isFrozen) drawOver(canvas, GameAssets.frost, 20);
    if (shieldTime > 0) drawOver(canvas, GameAssets.shield, 22);
    if (_slowTime > 0) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(width / 2, height),
          width: width * 1.2,
          height: 16,
        ),
        _slowPaint,
      );
    }
    if (!isDefeated && healthFraction < 1) _drawHealth(canvas);
    if (brain.isWindingUp && !isFrozen && !isDefeated) {
      // A clear "!" bubble, so attacks never rely on sound alone.
      final center = Offset(width / 2, -44 * bodyScale);
      canvas
        ..drawCircle(center, 17, _alert)
        ..drawCircle(center, 17, _alertInk)
        ..drawLine(center.translate(0, -9), center.translate(0, 2), _alertInk)
        ..drawCircle(center.translate(0, 9), 1.2, _alertInk);
    }
  }

  static final Paint _barBack = Paint()..color = const Color(0xFFFFFDF5);
  static final Paint _barFill = Paint();

  void _drawHealth(Canvas canvas) {
    final w = 64 * bodyScale;
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH((width - w) / 2, height + 10, w, 10),
      const Radius.circular(5),
    );
    final f = healthFraction;
    canvas
      ..drawRRect(bar, _barBack)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bar.left, bar.top, w * f, 10),
          const Radius.circular(5),
        ),
        _barFill
          ..color = f > 0.5
              ? const Color(0xFF6CCBA4)
              : f > 0.25
              ? const Color(0xFFFFCF5C)
              : const Color(0xFFFF9F91),
      )
      ..drawRRect(bar, _barInk);
  }

  static final Paint _barInk = Paint()
    ..color = const Color(0xFF354B66)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;

  static final Paint _slowPaint = Paint()..color = const Color(0x99A8E6CF);
}
