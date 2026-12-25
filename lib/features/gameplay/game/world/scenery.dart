import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../app/constants/game_constants.dart';
import '../game_assets.dart';
import '../snowball_game.dart';
import 'scenery_layout.dart';

/// Screen-filling sky with drifting clouds and the odd bird.
class SkyBackdrop extends Component with HasGameReference<SnowballGame> {
  SkyBackdrop(this.region);

  /// Where the sun is painted, as a share of the picture.
  static const double sunX = 1060 / 1280;
  static const double sunY = 130 / 720;

  /// The part of the sky that fills a screen of this shape. It is cropped,
  /// never stretched, and narrow screens keep the sun in view.
  static Rect crop(Image sky, double width, double height) {
    final fit = math.min(sky.width / width, sky.height / height);
    final w = width * fit;
    return Rect.fromLTWH((sky.width - w) * 0.88, 0, w, height * fit);
  }

  final String region;
  final Paint _paint = Paint()..filterQuality = FilterQuality.low;
  final Paint _bird = Paint()
    ..color = const Color(0xAA354B66)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round;
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final view = game.canvasSize;
    final sky = game.images.fromCache(GameAssets.sky(region));
    canvas.drawImageRect(
      sky,
      crop(sky, view.x, view.y),
      Rect.fromLTWH(0, 0, view.x, view.y),
      _paint,
    );
    final cloud = game.images.fromCache(GameAssets.cloud);
    for (var i = 0; i < 4; i++) {
      final w = view.x * (0.16 + 0.04 * (i % 3));
      final h = w * cloud.height / cloud.width;
      final span = view.x + w * 2;
      final x = (i * span * 0.29 + _time * (7 + i * 3)) % span - w;
      canvas.drawImageRect(
        cloud,
        Rect.fromLTWH(0, 0, cloud.width.toDouble(), cloud.height.toDouble()),
        Rect.fromLTWH(x, view.y * (0.05 + 0.075 * (i * 2 % 3)), w, h),
        _paint,
      );
    }
    _drawBirds(canvas, view.x, view.y);
  }

  void _drawBirds(Canvas canvas, double w, double h) {
    for (var i = 0; i < 3; i++) {
      final x = (_time * 38 + i * 46) % (w * 1.6) - 60;
      final y = h * 0.2 + math.sin(_time * 1.3 + i) * 12 + i * 13;
      final flap = math.sin(_time * 9 + i * 1.7) * 6;
      canvas
        ..drawArc(Rect.fromLTWH(x - 14, y - flap, 14, 10), math.pi * 1.1, math.pi * 0.8, false, _bird)
        ..drawArc(Rect.fromLTWH(x, y - flap, 14, 10), math.pi * 1.1, math.pi * 0.8, false, _bird);
    }
  }
}

/// A wide picture that scrolls slower (or faster) than the battlefield.
class ParallaxLayer extends Component with HasGameReference<SnowballGame> {
  ParallaxLayer({
    required this.asset,
    required this.depth,
    required this.top,
    required this.height,
    required int priority,
  }) : super(priority: priority);

  final String asset;

  /// 0 sticks to the ground; 1 sticks to the screen.
  final double depth;
  final double top;
  final double height;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  double get offset =>
      SceneryLayout.layerLeft + game.camera.visibleWorldRect.left * depth;

  @override
  void render(Canvas canvas) {
    final image = game.images.fromCache(asset);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(offset, top, SceneryLayout.layerWidth, height),
      _paint,
    );
  }
}

/// Warm windows that glow and flicker gently on the middle layer.
class WindowGlow extends Component with HasGameReference<SnowballGame> {
  WindowGlow(this.region, this.layer) : super(priority: -7);

  final String region;
  final ParallaxLayer layer;
  final Paint _paint = Paint()
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final spots = SceneryLayout.windows[region] ?? const [];
    for (var i = 0; i < spots.length; i++) {
      final a = 0.28 + 0.14 * math.sin(_time * (1.2 + i % 3 * 0.5) + i * 2);
      canvas.drawCircle(
        Offset(layer.offset + spots[i].$1, layer.top + spots[i].$2),
        17,
        _paint..color = const Color(0xFFFFE28A).withValues(alpha: a),
      );
    }
  }
}

/// A tree that sways softly in the wind.
class SwayingTree extends PositionComponent with HasGameReference<SnowballGame> {
  SwayingTree({required this.region, required double x, required double scale})
    : super(
        position: Vector2(x, GameConstants.groundY - 6),
        size: Vector2(190, 270) * scale,
        anchor: Anchor.bottomCenter,
        priority: -5,
      );

  final String region;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  double _time = 0;

  @override
  void update(double dt) {
    _time += dt;
    angle = math.sin(_time * 0.9 + x) * 0.018;
  }

  @override
  void render(Canvas canvas) {
    final image = game.images.fromCache(GameAssets.tree(region));
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      size.toRect(),
      _paint,
    );
  }
}

/// Falling snow in screen space.
class Snowfall extends Component with HasGameReference<SnowballGame> {
  Snowfall(math.Random random)
    : _seeds = List.generate(
        55 * 3,
        (_) => random.nextDouble(),
        growable: false,
      );

  final List<double> _seeds;
  final Paint _paint = Paint()..color = const Color(0xCCFFFDF5);
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final view = game.canvasSize;
    for (var i = 0; i < _seeds.length; i += 3) {
      final depth = 0.4 + _seeds[i + 2] * 0.6;
      final y = (_seeds[i + 1] + _time * 0.07 * depth) % 1 * (view.y + 20) - 10;
      final x =
          (_seeds[i] * view.x + math.sin(_time * depth + i) * 22) % view.x;
      canvas.drawCircle(Offset(x, y), 1.3 + depth * 2.2, _paint);
    }
  }
}
