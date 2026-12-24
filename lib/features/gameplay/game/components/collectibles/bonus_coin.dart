import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../game_assets.dart';
import '../../snowball_game.dart';

/// Pops out of a snowman and flies up. The coins are credited on spawn.
class BonusCoin extends PositionComponent with HasGameReference<SnowballGame> {
  BonusCoin(double x, double y)
    : super(
        position: Vector2(x, y),
        size: Vector2.all(44),
        anchor: Anchor.center,
        priority: 40,
      );

  static const int value = 5;
  static const double _life = 1.1;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  double _time = 0;

  @override
  void update(double dt) {
    _time += dt;
    y -= (170 - _time * 130) * dt;
    if (_time > _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final image = game.images.fromCache(GameAssets.coin);
    final squash = math.cos(_time * 9).abs().clamp(0.15, 1.0);
    canvas
      ..translate(width / 2, 0)
      ..scale(squash, 1)
      ..translate(-width / 2, 0)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        size.toRect(),
        _paint,
      );
  }
}
