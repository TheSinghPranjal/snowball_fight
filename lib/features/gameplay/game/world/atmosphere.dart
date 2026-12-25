import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../app/constants/game_constants.dart';
import '../game_assets.dart';
import '../snowball_game.dart';
import 'scenery.dart';
import 'scenery_layout.dart';

/// Loads the water shader once. Until it is ready, or on a device that cannot
/// run it, water is drawn as a plain painted gradient.
abstract final class WaterShader {
  static FragmentProgram? _program;
  static bool _requested = false;

  static FragmentProgram? get program {
    if (!_requested) {
      _requested = true;
      unawaited(
        FragmentProgram.fromAsset(
          'shaders/water.frag',
        ).then<void>((p) => _program = p, onError: (Object _) {}),
      );
    }
    return _program;
  }
}

/// Moving water that mirrors the scenery behind it.
class Water extends Component with HasGameReference<SnowballGame> {
  /// The lagoon between the far hills and the islands.
  Water.lagoon(this.region, this.far, this.mid)
    : top = SceneryLayout.lagoonTop,
      _bottom = SceneryLayout.groundTop + 34,
      _mirror = SceneryLayout.lagoonTop,
      _midAmount = 0,
      _shore = 0,
      super(priority: -9);

  /// The near bank, which only tall screens can see.
  Water.nearShore(this.region, this.far, this.mid)
    : top = SceneryLayout.shoreTop,
      _bottom = null,
      _mirror = SceneryLayout.midTop + SceneryLayout.midHeight - 14,
      _midAmount = 1,
      _shore = 16,
      super(priority: -6);

  final String region;
  final ParallaxLayer far;
  final ParallaxLayer mid;
  final double top;
  final double? _bottom;
  final double _mirror;
  final double _midAmount;
  final double _shore;

  final Paint _paint = Paint();
  FragmentShader? _shader;
  double _time = 0;

  (Color, Color) get _colours => switch (region) {
    'bay' => (const Color(0xFFA6E6E4), const Color(0xFF55B4CF)),
    'castle' => (const Color(0xFFC3D3F7), const Color(0xFF8FA6DE)),
    _ => (const Color(0xFFB9E2F0), const Color(0xFF7DBBDC)),
  };

  @override
  void update(double dt) => _time += dt;

  @override
  void onRemove() {
    _shader?.dispose();
    _shader = null;
    super.onRemove();
  }

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect;
    final bottom = _bottom ?? view.bottom;
    if (view.bottom <= top) return;
    final area = Rect.fromLTRB(view.left - 2, top, view.right + 2, bottom + 2);
    final (shallow, deep) = _colours;
    final shader = _shader ??= WaterShader.program?.fragmentShader();
    if (shader == null) {
      _paint.shader = Gradient.linear(area.topLeft, area.bottomLeft, [
        shallow,
        deep,
      ]);
    } else {
      final values = [
        _time, top, bottom, _mirror, far.offset, mid.offset, _midAmount, _shore, //
        shallow.r, shallow.g, shallow.b, deep.r, deep.g, deep.b,
      ];
      for (var i = 0; i < values.length; i++) {
        shader.setFloat(i, values[i]);
      }
      const smooth = FilterQuality.low;
      shader
        ..setImageSampler(0, game.images.fromCache(far.asset), filterQuality: smooth)
        ..setImageSampler(1, game.images.fromCache(mid.asset), filterQuality: smooth)
        ..setImageSampler(2, game.images.fromCache(GameAssets.flow), filterQuality: smooth);
      _paint.shader = shader;
    }
    canvas.drawRect(area, _paint);
  }
}

/// Draws the shared soft blob, tinted: mist, glows and shadows all use it, so
/// nothing needs a blur while the game runs.
class SoftBrush {
  final Paint _paint = Paint()..filterQuality = FilterQuality.low;

  void draw(
    Canvas canvas,
    Image soft,
    Rect rect,
    Color color, {
    BlendMode blend = BlendMode.srcOver,
  }) {
    canvas.drawImageRect(
      soft,
      Rect.fromLTWH(0, 0, soft.width.toDouble(), soft.height.toDouble()),
      rect,
      _paint
        ..blendMode = blend
        ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// Mist drifting over the ground behind the fighters, and spray where waves
/// meet the rocks.
class MistAndSpray extends Component with HasGameReference<SnowballGame> {
  MistAndSpray(this.region, this.mid) : super(priority: -7);

  final String region;
  final ParallaxLayer mid;
  final SoftBrush _brush = SoftBrush();
  final Paint _drop = Paint();
  double _time = 0;

  double get _density => switch (region) {
    'bay' => 0.62,
    'forest' => 0.55,
    'castle' => 0.5,
    _ => 0.35,
  };

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect;
    final soft = game.images.fromCache(GameAssets.soft);
    if (region == 'bay') {
      for (final (i, x) in SceneryLayout.lagoonRocks.indexed) {
        _spray(canvas, mid.offset + x, SceneryLayout.groundTop - 12, i);
      }
    }
    final span = view.width + 900;
    for (var i = 0; i < 6; i++) {
      final w = 460.0 + 90 * (i % 3);
      final x = view.left - 450 + (i * span * 0.37 + _time * (9 + i * 3)) % span;
      final y = 492 + 16 * math.sin(_time * 0.3 + i * 2.1) - 14 * (i % 3);
      final a = _density * (0.75 + 0.25 * math.sin(_time * 0.5 + i));
      _brush.draw(
        canvas,
        soft,
        Rect.fromCenter(center: Offset(x, y), width: w, height: 104),
        const Color(0xFFF6FBFF).withValues(alpha: a),
      );
    }
  }

  /// Each wave throws one handful of drops, then rests.
  void _spray(Canvas canvas, double x, double y, int seed) {
    final wave = _time * 0.38 + seed * 0.29;
    final t = (wave % 1) * 2.4;
    if (t >= 1) return;
    for (var i = 0; i < 11; i++) {
      final r = math.sin((i * 12.9 + seed * 78.2 + wave.floor() * 3.7)) * 0.5 + 0.5;
      final vx = (i - 5) * 9.0 + r * 12;
      final rise = (46 + 40 * r) * t - 92 * t * t;
      canvas.drawCircle(
        Offset(x + vx * t, y - rise),
        (1.4 + r * 2.4) * (1 - t * 0.5),
        _drop..color = const Color(0xFFFDFFFF).withValues(alpha: 0.9 * (1 - t)),
      );
    }
  }
}

/// Soft shafts of sunlight through the winter haze.
class SunHaze extends Component with HasGameReference<SnowballGame> {
  SunHaze() : super(priority: -5);

  static const int _rays = 6;
  final Float32List _points = Float32List(_rays * 24);
  final Int32List _tints = Int32List(_rays * 12);
  final Paint _paint = Paint()..blendMode = BlendMode.plus;
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect;
    final sky = game.images.fromCache(GameAssets.sky(game.setup.level.background));
    final crop = SkyBackdrop.crop(sky, view.width, view.height);
    final sun = Offset(
      view.left + (SkyBackdrop.sunX * sky.width - crop.left) / crop.width * view.width,
      view.top + SkyBackdrop.sunY * sky.height / crop.height * view.height,
    );
    final length = view.height * 1.05;
    for (var i = 0; i < _rays; i++) {
      final angle = 1.45 + i * 0.27 + math.sin(_time * 0.11 + i * 1.9) * 0.05;
      final half = 0.05 + 0.025 * (i % 3);
      final glow = 0.13 + 0.05 * math.sin(_time * 0.4 + i * 2.3);
      final bright = Color.fromRGBO(255, 236, 190, glow).toARGB32();
      final faint = Color.fromRGBO(255, 236, 190, glow * 0.1).toARGB32();
      const clear = 0x00FFECBE;
      Offset at(double a, double r) =>
          sun + Offset(math.cos(a), math.sin(a)) * r;
      // Two strips, bright along the middle and clear at both edges.
      final start = view.height * 0.06;
      final corners = <Offset>[];
      final tints = <int>[];
      for (final edge in [angle - half, angle + half]) {
        final a = at(edge, start), b = at(edge, length);
        final c = at(angle, start), d = at(angle, length);
        corners.addAll([a, c, b, b, c, d]);
        tints.addAll([clear, bright, clear, clear, bright, faint]);
      }
      for (var k = 0; k < 12; k++) {
        _points[i * 24 + k * 2] = corners[k].dx;
        _points[i * 24 + k * 2 + 1] = corners[k].dy;
        _tints[i * 12 + k] = tints[k];
      }
    }
    final fan = Vertices.raw(VertexMode.triangles, _points, colors: _tints);
    canvas.drawVertices(fan, BlendMode.dst, _paint);
    fan.dispose();
  }
}

/// A lantern on a post: a bright core, a wide bloom and a pool of light.
class Lantern extends PositionComponent with HasGameReference<SnowballGame> {
  Lantern(double x)
    : super(
        position: Vector2(x, GameConstants.groundY - 8),
        size: Vector2(64, 160),
        anchor: Anchor.bottomCenter,
        priority: -4,
      );

  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  final SoftBrush _brush = SoftBrush();
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final soft = game.images.fromCache(GameAssets.soft);
    final image = game.images.fromCache(GameAssets.lantern);
    final flicker =
        0.88 + 0.08 * math.sin(_time * 5.1 + x) + 0.04 * math.sin(_time * 13 + x);
    final lamp = Offset(width / 2, height * 0.17);
    Rect around(Offset c, double w, double h) =>
        Rect.fromCenter(center: c, width: w, height: h);
    _brush
      ..draw(
        canvas,
        soft,
        around(Offset(width / 2, height), 210, 40),
        const Color(0xFFFFC869).withValues(alpha: 0.6 * flicker),
      )
      ..draw(
        canvas,
        soft,
        around(lamp, 200, 200),
        const Color(0xFFFFC45E).withValues(alpha: 0.62 * flicker),
      );
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      size.toRect(),
      _paint,
    );
    _brush.draw(
      canvas,
      soft,
      around(lamp, 74, 74),
      const Color(0xFFFFD98A).withValues(alpha: 0.8 * flicker),
      blend: BlendMode.plus,
    );
  }
}

/// Rocks on the near bank of tall screens.
class ShoreRock extends PositionComponent with HasGameReference<SnowballGame> {
  ShoreRock({required double x, required this.asset, required double scale})
    : super(
        position: Vector2(x, SceneryLayout.shoreTop + 26),
        size: Vector2(150, 95) * scale,
        anchor: Anchor.bottomCenter,
        priority: -4,
      );

  final String asset;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  final SoftBrush _brush = SoftBrush();

  @override
  void render(Canvas canvas) {
    // Only with the water: a phone would show just their tips.
    if (game.camera.visibleWorldRect.bottom < SceneryLayout.shoreTop + 20) return;
    _brush.draw(
      canvas,
      game.images.fromCache(GameAssets.soft),
      Rect.fromCenter(
        center: Offset(width / 2, height),
        width: width * 1.35,
        height: height * 0.42,
      ),
      const Color(0x99284268),
    );
    final image = game.images.fromCache(asset);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      size.toRect(),
      _paint,
    );
  }
}
