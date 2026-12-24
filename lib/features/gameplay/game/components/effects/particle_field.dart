import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../projectiles/snowball_kind.dart';

/// Every snow puff and sparkle in one component with a fixed-size pool, so
/// effects never allocate during play.
class ParticleField extends Component {
  ParticleField(this._random) : super(priority: 35);

  static const int capacity = 280;
  static const int _stride = 7; // x, y, vx, vy, age, life, radius

  final math.Random _random;
  final List<double> _data = List.filled(capacity * _stride, 0);
  final List<Color> _colors = List.filled(capacity, const Color(0xFFFFFFFF));
  final Paint _paint = Paint();
  static final Paint _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  int _next = 0;

  static const _snow = [
    Color(0xFFFFFDF5),
    Color(0xFFE3F5FD),
    Color(0xFFB9E7FA),
  ];
  static const _rainbow = [
    Color(0xFFFF9F91),
    Color(0xFFFFE28A),
    Color(0xFFA8E6CF),
    Color(0xFF70C9F2),
    Color(0xFFD8CCF5),
  ];

  void _emit(double x, double y, double vx, double vy, double life, double r, Color c) {
    final i = _next * _stride;
    _data[i] = x;
    _data[i + 1] = y;
    _data[i + 2] = vx;
    _data[i + 3] = vy;
    _data[i + 4] = 0;
    _data[i + 5] = life;
    _data[i + 6] = r;
    _colors[_next] = c;
    _next = (_next + 1) % capacity;
  }

  void puff(double x, double y, {int count = 12, double power = 1, bool colourful = false}) {
    final palette = colourful ? _rainbow : _snow;
    for (var n = 0; n < count; n++) {
      final a = _random.nextDouble() * math.pi * 2;
      final s = (50 + _random.nextDouble() * 170) * power;
      _emit(
        x,
        y,
        math.cos(a) * s,
        math.sin(a) * s - 70 * power,
        0.4 + _random.nextDouble() * 0.4,
        3 + _random.nextDouble() * 6,
        palette[_random.nextInt(palette.length)],
      );
    }
  }

  void trail(double x, double y, SnowballKind kind) {
    final color = switch (kind) {
      SnowballKind.rainbow => _rainbow[_random.nextInt(_rainbow.length)],
      SnowballKind.sticky => const Color(0xFFA8E6CF),
      SnowballKind.chill => const Color(0xFF70C9F2),
      SnowballKind.rapid => const Color(0xFFFFE28A),
      _ => _snow[1],
    };
    _emit(x, y, 0, 10, 0.35, kind.radius * 0.35, color);
  }

  @override
  void update(double dt) {
    for (var i = 0; i < _data.length; i += _stride) {
      if (_data[i + 4] >= _data[i + 5]) continue;
      _data[i + 4] += dt;
      _data[i + 3] += 320 * dt;
      _data[i] += _data[i + 2] * dt;
      _data[i + 1] += _data[i + 3] * dt;
    }
  }

  @override
  void render(Canvas canvas) {
    for (var n = 0; n < capacity; n++) {
      final i = n * _stride;
      final left = 1 - _data[i + 4] / math.max(_data[i + 5], 1e-6);
      if (_data[i + 5] == 0 || left <= 0) continue;
      final r = _data[i + 6] * (0.4 + 0.6 * left);
      final at = Offset(_data[i], _data[i + 1]);
      canvas.drawCircle(at, r, _paint..color = _colors[n].withValues(alpha: left));
      if (r > 4) {
        canvas.drawCircle(
          at,
          r,
          _edge..color = const Color(0xFF354B66).withValues(alpha: left * 0.3),
        );
      }
    }
  }
}
