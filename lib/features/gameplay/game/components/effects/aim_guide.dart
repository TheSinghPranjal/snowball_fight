import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../app/constants/game_constants.dart';
import '../../../domain/systems/ballistics.dart';
import '../../snowball_game.dart';

/// Dotted flight path, landing target and power arc while aiming.
class AimGuide extends Component with HasGameReference<SnowballGame> {
  AimGuide() : super(priority: 32);

  final Paint _dot = Paint()..color = const Color(0xFFFFFDF5);
  final Paint _ink = Paint()
    ..color = const Color(0xFF354B66)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  final Paint _target = Paint()..color = const Color(0x88FF9F91);
  double _time = 0;

  /// Where the aimed snowball will land (or bump into cover).
  double landingX = 0;

  @override
  void update(double dt) {
    _time += dt;
    final p = game.battle.player;
    if (p.aiming) {
      landingX = _trace((_, _, _) {}).x;
    }
  }

  /// Walks the flight path, reporting each dot, and returns the end point.
  Vec _trace(void Function(int index, double x, double y) visit) {
    final p = game.battle.player;
    final from = p.handPosition;
    final v = p.aimVelocity;
    final end = Ballistics.timeToHeight(from, v, GameConstants.groundY) ?? 0;
    const step = 0.075;
    var point = from;
    for (var i = 1; i * step < end; i++) {
      point = Ballistics.positionAt(from, v, i * step);
      if (game.battle.movement.isInsideSolid(point.x, point.y)) return point;
      visit(i, point.x, point.y);
    }
    return Ballistics.positionAt(from, v, end);
  }

  @override
  void render(Canvas canvas) {
    if (!game.battle.player.aiming) return;
    final pulse = (_time * 2) % 1;
    final end = _trace((i, x, y) {
      final r = (i + pulse) % 3 < 1 ? 6.5 : 4.5;
      canvas
        ..drawCircle(Offset(x, y), r, _dot)
        ..drawCircle(Offset(x, y), r, _ink);
    });
    final ring = Rect.fromCenter(
      center: Offset(end.x, end.y),
      width: 74 + pulse * 14,
      height: 24 + pulse * 5,
    );
    canvas
      ..drawOval(ring, _target)
      ..drawOval(ring, _ink)
      ..drawOval(ring.deflate(9), _ink);
  }
}
