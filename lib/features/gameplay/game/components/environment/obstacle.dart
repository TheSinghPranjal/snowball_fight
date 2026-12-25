import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../../../app/constants/game_constants.dart';
import '../../../domain/entities/level_config.dart';
import '../../game_assets.dart';
import '../../snowball_game.dart';
import '../../world/atmosphere.dart';

/// Solid scenery: blocks walking, and gives cover from snowballs.
class Obstacle extends PositionComponent
    with CollisionCallbacks, HasGameReference<SnowballGame> {
  Obstacle({required this.type, required double x, double? height})
    : super(
        anchor: Anchor.bottomCenter,
        priority: 8,
        position: Vector2(x, GameConstants.groundY),
        size: _sizeOf(type, height),
      );

  static Vector2 _sizeOf(ObstacleType t, double? height) => switch (t) {
    ObstacleType.snowPile => Vector2(136, 62),
    ObstacleType.fence => Vector2(124, 84),
    ObstacleType.snowman => Vector2(86, 126),
    ObstacleType.iceBlock => Vector2(100, 104),
    ObstacleType.crate => Vector2(92, 88),
    ObstacleType.stump => Vector2(92, 64),
    ObstacleType.igloo => Vector2(176, 108),
    ObstacleType.platform => Vector2(230, height ?? 110),
  };

  final ObstacleType type;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  static final SoftBrush _shade = SoftBrush();
  double _wobble = 0;
  int _hits = 0;
  bool _gone = false;

  /// A snow pile crumbles after a few hits, opening the battlefield.
  static const int snowPileHits = 4;

  bool get isSolid => !_gone;
  double get left => x - width / 2;
  double get right => x + width / 2;
  double get top => y - height;

  @override
  Future<void> onLoad() async =>
      add(RectangleHitbox()..collisionType = CollisionType.passive);

  /// Reacts to a snowball. Returns true when a hidden coin should pop out.
  bool bump() {
    _wobble = 0.4;
    _hits++;
    if (type == ObstacleType.snowPile && _hits >= snowPileHits) {
      _gone = true;
      game.battle.particles.puff(x, y - height / 2, count: 24, power: 1.6);
      removeFromParent();
    }
    return type == ObstacleType.snowman && _hits == 1;
  }

  @override
  void update(double dt) => _wobble = math.max(0, _wobble - dt);

  @override
  void render(Canvas canvas) {
    final image = game.images.fromCache(GameAssets.obstacle(type));
    final soft = game.images.fromCache(GameAssets.soft);
    _shade
      ..draw(
        canvas,
        soft,
        Rect.fromCenter(
          center: Offset(width / 2 - 16, height + 2),
          width: width * 1.75,
          height: 46,
        ),
        const Color(0x80284268),
      )
      ..draw(
        canvas,
        soft,
        Rect.fromCenter(
          center: Offset(width / 2, height + 1),
          width: width * 1.3,
          height: 18,
        ),
        const Color(0xA61E3254),
      );
    canvas.save();
    if (_wobble > 0) {
      canvas
        ..translate(width / 2, height)
        ..skew(math.sin(_wobble * 40) * _wobble * 0.25, 0)
        ..translate(-width / 2, -height);
    }
    // Art has a soft margin of 8% around the solid shape.
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTRB(-width * .08, -height * .12, width * 1.08, height * 1.06),
      _paint,
    );
    canvas.restore();
  }
}
