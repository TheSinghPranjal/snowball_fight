import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../app/constants/game_constants.dart';
import '../../snowball_game.dart';
import '../projectiles/snowball.dart';

/// Snowball shadows, plus landing warnings when the dodge helper is on.
class GroundMarkers extends Component with HasGameReference<SnowballGame> {
  GroundMarkers() : super(priority: 6);

  final Paint _shadow = Paint()..color = const Color(0x40354B66);
  final Paint _warn = Paint();
  final Paint _warnInk = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;

  @override
  void render(Canvas canvas) {
    const y = GameConstants.groundY + 4;
    for (final ball in game.battle.projectiles.pool) {
      if (!ball.live) continue;
      final r = ball.kind.radius;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(ball.x, y), width: r * 2, height: r * 0.7),
        _shadow,
      );
      if (ball.team != Team.enemy || !game.setup.dodgeHelper) continue;
      final near = (1 - ball.timeToLanding / 1.6).clamp(0.15, 1.0);
      final spot = Rect.fromCenter(
        center: Offset(ball.landingX, y),
        width: 110 - 40 * near,
        height: 30 - 10 * near,
      );
      canvas
        ..drawOval(spot, _warn..color = const Color(0xFFFF9F91).withValues(alpha: near * 0.6))
        ..drawOval(spot, _warnInk..color = const Color(0xFFD9604F).withValues(alpha: near));
    }
  }
}
