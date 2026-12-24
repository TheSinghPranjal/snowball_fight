import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../snowball_game.dart';

/// Little arrows at the screen edge, pointing at opponents out of view.
class OffscreenHints extends Component with HasGameReference<SnowballGame> {
  OffscreenHints() : super(priority: 46);

  static final Paint _fill = Paint()..color = const Color(0xFFFF9F91);
  static final Paint _ink = Paint()
    ..color = const Color(0xFF354B66)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeJoin = StrokeJoin.round;
  static final Path _arrow = Path()
    ..moveTo(16, 0)
    ..lineTo(-10, -17)
    ..lineTo(-10, 17)
    ..close();
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect;
    for (final e in game.battle.activeEnemies) {
      if (e.x < view.right - 20) continue;
      canvas
        ..save()
        ..translate(
          view.right - 34 + math.sin(_time * 5) * 6,
          e.y - e.height * 0.6,
        )
        ..drawPath(_arrow, _fill)
        ..drawPath(_arrow, _ink)
        ..restore();
    }
  }
}
