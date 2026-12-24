import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/features/gameplay/domain/systems/ballistics.dart';

void main() {
  test('solveForTime lands on the target at the requested time', () {
    const from = (x: 240.0, y: 440.0), to = (x: 1200.0, y: 500.0);
    final v = Ballistics.solveForTime(from, to, 1.3);
    final p = Ballistics.positionAt(from, v, 1.3);
    expect(p.x, closeTo(to.x, 1e-6));
    expect(p.y, closeTo(to.y, 1e-6));
  });

  test('flight is a curve: rises, then falls', () {
    final v = Ballistics.velocityFrom(angleDegrees: 45, power: 800, facing: 1);
    const o = (x: 0.0, y: 0.0);
    expect(v.y, lessThan(0));
    final half = Ballistics.timeToHeight(o, v, 0)! / 2;
    expect(Ballistics.positionAt(o, v, half).y, lessThan(-100));
  });

  test('timeToHeight matches positionAt', () {
    const o = (x: 10.0, y: 440.0);
    final v = Ballistics.velocityFrom(angleDegrees: 30, power: 700, facing: 1);
    final t = Ballistics.timeToHeight(o, v, 540)!;
    expect(Ballistics.positionAt(o, v, t).y, closeTo(540, 1e-6));
  });

  test('comfortableThrow hits targets across the battlefield', () {
    const from = (x: 240.0, y: 440.0);
    for (var x = 700.0; x <= 1600; x += 50) {
      final to = (x: x, y: 480.0);
      final aim = Ballistics.comfortableThrow(from, to);
      final v = Ballistics.velocityFrom(angleDegrees: aim.angle, power: aim.power, facing: 1);
      final t = Ballistics.timeToHeight(from, v, to.y)!;
      expect(Ballistics.positionAt(from, v, t).x, closeTo(x, 25), reason: 'x=$x');
    }
  });
}
