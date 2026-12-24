import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../app/constants/game_constants.dart';
import '../../../../../core/audio/game_audio.dart';
import '../../../domain/entities/special_attack.dart';
import '../../game_assets.dart';
import '../../snowball_game.dart';
import '../fighters/enemy.dart';

/// Base for the three spells: a timed show with one moment of [impact].
abstract class SpecialAttackComponent extends Component
    with HasGameReference<SnowballGame> {
  SpecialAttackComponent({
    required this.duration,
    required this.impactAt,
    required this.sfx,
  }) : super(priority: 34);

  factory SpecialAttackComponent.of(SpecialAttackType type) => switch (type) {
    SpecialAttackType.aurora => AuroraAttack(),
    SpecialAttackType.iceDragon => IceDragonAttack(),
    SpecialAttackType.icicleStorm => IcicleStormAttack(),
  };

  final double duration;
  final double impactAt;
  final Sfx sfx;
  final Paint paint = Paint()..filterQuality = FilterQuality.medium;
  double time = 0;
  bool _landed = false;

  /// 0→1→0 envelope for fading the sky show in and out.
  double get glow => math.min(1, math.min(time / 0.35, (duration - time) / 0.4)).clamp(0, 1).toDouble();

  void impact(Enemy enemy);

  @override
  void onMount() {
    super.onMount();
    game.callbacks.audio.play(sfx);
  }

  @override
  void update(double dt) {
    time += dt;
    if (!_landed && time >= impactAt) {
      _landed = true;
      for (final e in game.battle.activeEnemies.toList()) {
        impact(e);
      }
    }
    if (time >= duration) removeFromParent();
  }

  void drawImage(Canvas canvas, String asset, Rect target) {
    final image = game.images.fromCache(asset);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      target,
      paint,
    );
  }
}

/// Level 1: northern lights, then a big magic snowball for everyone.
class AuroraAttack extends SpecialAttackComponent {
  AuroraAttack() : super(duration: 2.1, impactAt: 1.25, sfx: Sfx.aurora);

  @override
  void impact(Enemy enemy) {
    game.battle.particles.puff(enemy.x, enemy.y - 70, count: 22, power: 1.3, colourful: true);
    game.battle.combat.damageEnemy(enemy, SpecialAttackTuning.auroraDamage);
  }

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect;
    paint.color = Color.fromRGBO(255, 255, 255, glow * 0.9);
    final sway = math.sin(time * 2) * 30;
    drawImage(
      canvas,
      GameAssets.aurora,
      Rect.fromLTWH(view.left - 60 + sway, view.top, view.width + 120, 380),
    );
    paint.color = const Color(0xFFFFFFFF);
    if (time < 0.45 || time > impactAt) return;
    final t = (time - 0.45) / (impactAt - 0.45);
    for (final e in game.battle.activeEnemies) {
      final y = lerpDouble(view.top - 60, e.y - e.height * 0.6, t * t)!;
      drawImage(
        canvas,
        GameAssets.ball('rainbow'),
        Rect.fromCircle(center: Offset(e.x + (1 - t) * 60, y), radius: 40),
      );
    }
  }
}

/// Level 2: a friendly dragon flies past and freezes everyone.
class IceDragonAttack extends SpecialAttackComponent {
  IceDragonAttack() : super(duration: 2.4, impactAt: 1.35, sfx: Sfx.dragon);

  static const int _frames = 4;

  @override
  void impact(Enemy enemy) {
    game.battle.particles.puff(enemy.x, enemy.y - 60, count: 18);
    game.battle.combat.damageEnemy(enemy, SpecialAttackTuning.iceDragonDamage);
    if (!enemy.isDefeated) enemy.freeze(SpecialAttackTuning.freezeSeconds);
  }

  double get _x {
    final view = game.camera.visibleWorldRect;
    return lerpDouble(view.left - 260, view.right + 300, time / duration)!;
  }

  double get _y => 210 + math.sin(time * 4) * 34;

  @override
  void update(double dt) {
    super.update(dt);
    game.battle.particles.puff(_x - 60, _y + 60, count: 1, power: 0.7);
  }

  @override
  void render(Canvas canvas) {
    final image = game.images.fromCache(GameAssets.dragon);
    final w = image.width / _frames;
    final frame = (time * 9).floor() % _frames;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(frame * w, 0, w, image.height.toDouble()),
      Rect.fromCenter(center: Offset(_x, _y), width: 360, height: 360 * image.height / w),
      paint,
    );
  }
}

/// Level 3: soft cartoon icicles. Double damage, and it muddles their aim.
class IcicleStormAttack extends SpecialAttackComponent {
  IcicleStormAttack() : super(duration: 2.5, impactAt: 1.3, sfx: Sfx.icicle);

  static const int _icicles = 16;

  @override
  void impact(Enemy enemy) {
    game.battle.particles.puff(enemy.x, enemy.y - 80, count: 24, power: 1.4);
    game.battle.combat.damageEnemy(enemy, SpecialAttackTuning.icicleDamage);
    if (!enemy.isDefeated) enemy.confuse(SpecialAttackTuning.confuseSeconds);
  }

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect;
    canvas.drawRect(view, Paint()..color = Color.fromRGBO(112, 160, 200, glow * 0.28));
    paint.color = const Color(0xFFFFFFFF);
    for (var i = 0; i < _icicles; i++) {
      // Icicles rain only on the far side, staggered so the last lands late.
      final t = (time - 0.55 - (i * 7 % _icicles) * 0.045) / 0.75;
      if (t <= 0 || t >= 1) continue;
      final x = lerpDouble(800, game.setup.level.worldWidth, (i + 0.5) / _icicles)!;
      final y = lerpDouble(view.top + 60, GameConstants.groundY - 30, t * t)!;
      drawImage(canvas, GameAssets.icicle, Rect.fromCenter(center: Offset(x, y), width: 40, height: 96));
    }
    paint.color = Color.fromRGBO(255, 255, 255, glow);
    for (var i = 0; i < 5; i++) {
      final drift = math.sin(time * 1.6 + i) * 18;
      drawImage(
        canvas,
        GameAssets.stormCloud,
        Rect.fromLTWH(view.left + view.width * i / 4 - 210 + drift, view.top - 40 + (i.isOdd ? 26 : 0), 420, 190),
      );
    }
    paint.color = const Color(0xFFFFFFFF);
  }
}
