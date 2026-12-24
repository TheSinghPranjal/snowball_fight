import 'dart:math' as math;

import '../../../../app/constants/game_constants.dart';

/// A point or velocity in world space. Kept free of engine types on purpose.
typedef Vec = ({double x, double y});

/// Exact projectile motion under constant gravity (y points down).
///
/// The aim guide, the enemy AI and the live snowballs all use these formulas,
/// so what the guide shows is what the snowball does.
abstract final class Ballistics {
  static const double g = GameConstants.gravity;

  static Vec velocityFrom({
    required double angleDegrees,
    required double power,
    required int facing,
  }) {
    final a = angleDegrees * math.pi / 180;
    return (x: math.cos(a) * power * facing, y: -math.sin(a) * power);
  }

  static Vec positionAt(Vec origin, Vec velocity, double t) => (
    x: origin.x + velocity.x * t,
    y: origin.y + velocity.y * t + 0.5 * g * t * t,
  );

  /// Launch velocity that travels [from]→[to] in exactly [flightTime] seconds.
  static Vec solveForTime(Vec from, Vec to, double flightTime) => (
    x: (to.x - from.x) / flightTime,
    y: (to.y - from.y - 0.5 * g * flightTime * flightTime) / flightTime,
  );

  /// Seconds until a projectile falls to height [y], or null if it never does.
  static double? timeToHeight(Vec origin, Vec velocity, double y) {
    // 0.5 g t² + vy t + (y0 - y) = 0, taking the later (descending) root.
    final disc = velocity.y * velocity.y - 2 * g * (origin.y - y);
    if (disc < 0) return null;
    final t = (-velocity.y + math.sqrt(disc)) / g;
    return t < 0 ? null : t;
  }

  /// Angle and power for a comfortable throw that lands on [to].
  ///
  /// Used by the simple throw mode. Longer throws get more air time.
  static ({double angle, double power}) comfortableThrow(Vec from, Vec to) {
    final dx = (to.x - from.x).abs();
    final flight = 0.55 + dx / 1500;
    final v = solveForTime(from, to, flight);
    final power = math.sqrt(v.x * v.x + v.y * v.y);
    final angle = math.atan2(-v.y, v.x.abs()) * 180 / math.pi;
    return (
      angle: angle
          .clamp(GameConstants.minThrowAngle, GameConstants.maxThrowAngle)
          .toDouble(),
      power: power
          .clamp(GameConstants.minThrowPower, GameConstants.maxThrowPower)
          .toDouble(),
    );
  }
}
