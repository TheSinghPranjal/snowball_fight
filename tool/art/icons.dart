import 'dart:math' as math;
import 'dart:ui';

import 'fighters.dart';
import 'scenery.dart' show flake;
import 'sketch.dart';

const _wood = Color(0xFFC9966F), _gold = Color(0xFFFFCF5C), _blue = Color(0xFF6DB8EA), _green = Color(0xFF6CCBA4), _red = Color(0xFFF4776B), _purple = Color(0xFFB49AE8);

/// Every icon is drawn on a 100x100 board.
final Map<String, void Function(Sketch s)> icons = {
  // Items
  'items/mega_snowball': (s) {
    s.shape(circle(50, 52, 40), snow, shade: 9);
    s.canvas.drawCircle(const Offset(38, 50), 5, Paint()..color = ink);
    s.canvas.drawCircle(const Offset(62, 50), 5, Paint()..color = ink);
    s.stroke([const Offset(38, 64), const Offset(50, 73), const Offset(62, 64)], width: 3.5);
  },
  'items/rapid_snowball': (s) {
    for (final (y, l) in [(34.0, 6.0), (52.0, 2.0), (70.0, 10.0)]) {
      s.stroke([Offset(l, y), Offset(l + 26, y)], width: 5, color: _blue);
    }
    s.shape(circle(62, 52, 28), sunshine);
    s.shape(poly(const [Offset(66, 30), Offset(50, 55), Offset(61, 55), Offset(57, 76), Offset(76, 47), Offset(65, 47)]), _red, shade: 0, line: 2.4);
  },
  'items/sticky_snowball': (s) {
    s.shape(blob(const [Offset(16, 44), Offset(30, 12), Offset(72, 12), Offset(86, 46), Offset(80, 78), Offset(68, 70), Offset(58, 94), Offset(46, 74), Offset(32, 86), Offset(20, 70)]), mint);
    s.shape(circle(40, 40, 7), _green, shade: 1, line: 2);
    s.shape(circle(62, 50, 9), _green, shade: 1, line: 2);
  },
  'items/snowball_pack': (s) {
    s.shape(circle(34, 40, 18), snow);
    s.shape(circle(66, 40, 18), snow);
    s.shape(circle(50, 26, 18), snow);
    s.shape(rrect(14, 48, 72, 42, 8), _wood);
    s.shape(rrect(10, 44, 80, 13, 6), lighter(_wood, .3), shade: 2);
    flake(s, 50, 73, 12, snow, 3.5);
  },
  'items/rainbow_snowball': (s) {
    s.canvas..save()..clipPath(circle(50, 50, 38));
    for (final (i, c) in [coral, const Color(0xFFFFC27A), sunshine, mint, sky, lavender].indexed) {
      s.fill(circle(34, 86, 80.0 - i * 13), c, shade: 0);
    }
    s.canvas.restore();
    s.outline(circle(50, 50, 38));
    s.shape(star(84, 18, 11), _gold, shade: 0, line: 2);
    s.shape(star(16, 78, 8), _gold, shade: 0, line: 2);
  },
  'items/warm_mittens': (s) {
    for (final (dx, c) in [(-4.0, _red), (40.0, _red)]) {
      s.shape(blob([Offset(12 + dx, 70), Offset(10 + dx, 30), Offset(28 + dx, 14), Offset(46 + dx, 30), Offset(46 + dx, 70)]), c);
      s.shape(oval(48 + dx, 50, 15, 24), c, shade: 2);
      s.shape(rrect(8 + dx, 64, 42, 17, 7), snow, shade: 3);
      flake(s, 27 + dx, 42, 9, snow, 3);
    }
  },
  'items/winter_shield': (s) {
    s.shape(Path()..moveTo(50, 8)..quadraticBezierTo(70, 20, 88, 18)..quadraticBezierTo(90, 70, 50, 94)..quadraticBezierTo(10, 70, 12, 18)..quadraticBezierTo(30, 20, 50, 8)..close(), _blue);
    flake(s, 50, 50, 25, snow, 5);
  },
  'items/health_cocoa': (s) {
    s.outline(circle(76, 58, 15), width: 8);
    s.outline(circle(76, 58, 15), width: 4, color: coral);
    s.shape(rrect(18, 36, 56, 52, 12), coral);
    s.shape(oval(46, 38, 56, 18), const Color(0xFF8A5F49), shade: 0);
    s.shape(rrect(32, 28, 14, 12, 4), snow, shade: 1, line: 2);
    s.shape(rrect(48, 30, 13, 12, 4), snow, shade: 1, line: 2);
    s.shape(_heart(46, 66, 12), snow, shade: 0, line: 2.2);
    s.stroke([const Offset(36, 20), const Offset(42, 13), const Offset(36, 6)], width: 3, color: const Color(0xFF9FB4C8));
    s.stroke([const Offset(56, 20), const Offset(62, 13), const Offset(56, 6)], width: 3, color: const Color(0xFF9FB4C8));
  },
  'items/snow_boots': (s) {
    s.shape(blob(const [Offset(24, 14), Offset(24, 60), Offset(20, 86), Offset(60, 88), Offset(90, 86), Offset(86, 64), Offset(58, 54), Offset(58, 14)]), _purple);
    s.shape(rrect(18, 80, 74, 11, 5), const Color(0xFF7A67B8), shade: 1);
    s.shape(rrect(18, 10, 48, 17, 8), snow, shade: 3);
    for (final y in [38.0, 50.0]) {
      s.stroke([Offset(42, y), Offset(58, y + 4)], width: 3.4, color: sunshine);
    }
  },
  'items/ice_guard': (s) {
    s.shape(poly(const [Offset(50, 6), Offset(88, 34), Offset(76, 84), Offset(50, 96), Offset(24, 84), Offset(12, 34)]), const Color(0xFFA5DAF3));
    s.shape(_heart(50, 52, 22), coral);
    s.stroke([const Offset(26, 38), const Offset(42, 24)], width: 5, color: snow);
  },
  // UI
  'ui/coin': (s) {
    s.shape(circle(50, 50, 41), _gold);
    s.outline(circle(50, 50, 31), width: 2.4, color: const Color(0xFFC98F2E));
    flake(s, 50, 50, 20, const Color(0xFFC98F2E), 5);
  },
  'ui/star': (s) => s.shape(star(50, 54, 46), _gold),
  'ui/star_empty': (s) => s.shape(star(50, 54, 46), const Color(0xFFD5E3EE), shade: 4),
  'ui/heart': (s) => s.shape(_heart(50, 50, 40), _red),
  'ui/snowflake': (s) {
    s.shape(circle(50, 50, 42), _blue);
    flake(s, 50, 50, 30, snow, 6);
  },
  'ui/lock': (s) {
    final p = Path()..addArc(const Rect.fromLTRB(28, 10, 72, 66), math.pi, math.pi);
    s.line(p, 14, ink, .2);
    s.line(p, 7, const Color(0xFFC4D3E0), .2);
    s.shape(rrect(16, 42, 68, 48, 10), _gold);
    s.shape(circle(50, 62, 7), ink, shade: 0);
    s.stroke([const Offset(50, 64), const Offset(50, 77)], width: 6);
  },
  'ui/play': (s) => s.shape(blob(const [Offset(22, 8), Offset(94, 50), Offset(22, 92), Offset(20, 50)]), snow),
  'ui/shop': (s) {
    s.shape(rrect(16, 40, 68, 50, 4), const Color(0xFFFFE3C2));
    s.shape(rrect(24, 56, 20, 34, 3), _wood);
    s.shape(rrect(52, 56, 24, 19, 3), ice);
    for (var i = 0; i < 4; i++) {
      s.shape(Path()..moveTo(10 + i * 20, 16)..lineTo(30 + i * 20, 16)..lineTo(30 + i * 20, 42)..quadraticBezierTo(20 + i * 20, 54, 10 + i * 20, 42)..close(), i.isEven ? _red : snow, shade: 3);
    }
  },
  'ui/shield_shop': (s) => icons['items/winter_shield']!(s),
  'ui/bag': (s) {
    s.outline(circle(50, 22, 13), width: 6);
    s.shape(blob(const [Offset(16, 24), Offset(12, 90), Offset(50, 92), Offset(88, 90), Offset(84, 24), Offset(50, 16)]), _green);
    s.shape(rrect(26, 56, 48, 28, 8), lighter(_green, .35), shade: 3);
    s.shape(rrect(43, 50, 14, 14, 4), _gold, shade: 1);
  },
  'ui/map': (s) {
    s.shape(poly(const [Offset(8, 22), Offset(36, 12), Offset(36, 80), Offset(8, 90)]), const Color(0xFFFFE9C4));
    s.shape(poly(const [Offset(36, 12), Offset(64, 22), Offset(64, 90), Offset(36, 80)]), const Color(0xFFF6D9A6));
    s.shape(poly(const [Offset(64, 22), Offset(92, 12), Offset(92, 80), Offset(64, 90)]), const Color(0xFFFFE9C4));
    s.stroke([const Offset(18, 74), const Offset(40, 40), const Offset(62, 62)], width: 4, color: _blue);
    s.stroke([const Offset(70, 30), const Offset(84, 44)], width: 5, color: _red);
    s.stroke([const Offset(84, 30), const Offset(70, 44)], width: 5, color: _red);
  },
  'ui/gift': (s) {
    s.shape(rrect(16, 44, 68, 46, 6), coral);
    s.shape(rrect(10, 32, 80, 18, 6), lighter(coral, .25), shade: 3);
    s.shape(rrect(43, 32, 14, 58, 2), sunshine, shade: 2);
    s.shape(blob(const [Offset(50, 32), Offset(26, 26), Offset(26, 8), Offset(44, 14)]), sunshine, shade: 2);
    s.shape(blob(const [Offset(50, 32), Offset(74, 26), Offset(74, 8), Offset(56, 14)]), sunshine, shade: 2);
  },
  'ui/scroll': (s) {
    s.shape(rrect(20, 12, 60, 76, 6), const Color(0xFFFFF0CF));
    s.shape(rrect(12, 6, 76, 14, 7), _wood, shade: 2);
    s.shape(rrect(12, 82, 76, 14, 7), _wood, shade: 2);
    for (final (i, y) in [34.0, 50.0, 66.0].indexed) {
      s.stroke([Offset(30, y), Offset(34, y + 5), Offset(41, y - 5)], width: 4, color: i < 2 ? _green : const Color(0xFFC9D6E0));
      s.stroke([Offset(48, y), Offset(70, y)], width: 3.4, color: const Color(0xFF9FB4C8));
    }
  },
  'ui/gear': (s) {
    final p = Path();
    for (var i = 0; i < 32; i++) {
      final a = i * math.pi / 16, r = (i % 4 < 2) ? 44.0 : 33.0;
      final o = Offset(50 + math.cos(a) * r, 50 + math.sin(a) * r);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    s.shape(p..close(), const Color(0xFFA9BDD6));
    s.shape(circle(50, 50, 14), snow, shade: 2);
  },
  'ui/pause': (s) {
    s.shape(rrect(24, 16, 18, 68, 7), snow, shade: 4);
    s.shape(rrect(58, 16, 18, 68, 7), snow, shade: 4);
  },
  'ui/aim': (s) {
    s.shape(circle(50, 50, 40), snow);
    s.shape(circle(50, 50, 27), coral);
    s.shape(circle(50, 50, 13), snow, shade: 3);
    for (var k = 0; k < 4; k++) {
      final d = Offset.fromDirection(k * math.pi / 2);
      s.stroke([const Offset(50, 50) + d * 32, const Offset(50, 50) + d * 48], width: 5);
    }
  },
  'ui/throw': (s) {
    for (final (x, y) in [(10.0, 86.0), (22.0, 66.0), (36.0, 50.0)]) {
      s.shape(circle(x, y, 5), ice, shade: 0, line: 2);
    }
    s.shape(circle(66, 38, 28), snow, shade: 7);
    s.stroke([const Offset(52, 30), const Offset(58, 20), const Offset(70, 18)], width: 4, color: ice);
  },
  'ui/dodge': (s) {
    s.shape(poly(const [Offset(92, 50), Offset(54, 14), Offset(54, 34), Offset(34, 34), Offset(34, 66), Offset(54, 66), Offset(54, 86)]), snow);
    s.stroke([const Offset(8, 38), const Offset(24, 38)], width: 6, color: snow);
    s.stroke([const Offset(2, 50), const Offset(24, 50)], width: 6, color: snow);
    s.stroke([const Offset(8, 62), const Offset(24, 62)], width: 6, color: snow);
  },
  'ui/arrow': (s) => s.shape(poly(const [Offset(92, 50), Offset(48, 10), Offset(48, 32), Offset(10, 32), Offset(10, 68), Offset(48, 68), Offset(48, 90)]), snow),
  'ui/home': (s) {
    s.shape(rrect(22, 44, 56, 46, 4), const Color(0xFFFFE3C2));
    s.shape(rrect(42, 60, 17, 30, 4), _wood);
    s.shape(poly(const [Offset(8, 50), Offset(50, 10), Offset(92, 50)]), _red);
    s.snowCap(24, 76, 30, 20, drip: 5);
  },
  'ui/retry': (s) {
    final p = Path()..addArc(const Rect.fromLTRB(16, 16, 84, 84), -.6, 5.1);
    s.line(p, 19, ink, .3);
    s.line(p, 12, snow, .3);
    s.shape(poly(const [Offset(94, 12), Offset(92, 50), Offset(58, 36)]), snow, shade: 2);
  },
  'ui/trophy': (s) {
    s.outline(circle(24, 32, 14), width: 6);
    s.outline(circle(76, 32, 14), width: 6);
    s.shape(Path()..moveTo(24, 12)..lineTo(76, 12)..quadraticBezierTo(76, 58, 50, 62)..quadraticBezierTo(24, 58, 24, 12)..close(), _gold);
    s.shape(rrect(43, 58, 14, 18, 2), _gold, shade: 2);
    s.shape(rrect(26, 74, 48, 15, 5), _wood, shade: 3);
    s.shape(star(50, 33, 12), snow, shade: 0, line: 2);
  },
  'ui/check': (s) {
    s.shape(circle(50, 50, 42), _green);
    s.stroke([const Offset(28, 52), const Offset(44, 68)], width: 9, color: snow);
    s.stroke([const Offset(44, 68), const Offset(74, 34)], width: 9, color: snow);
  },
  'ui/crown': (s) => s.shape(poly(const [Offset(14, 84), Offset(6, 28), Offset(32, 50), Offset(50, 12), Offset(68, 50), Offset(94, 28), Offset(86, 84)]), _gold),
  'ui/aurora': (s) {
    s.shape(rrect(8, 8, 84, 84, 22), const Color(0xFF6E7FC9));
    s.canvas..save()..clipPath(rrect(10, 10, 80, 80, 20));
    for (final (i, c) in [mint, sky, lavender, coral].indexed) {
      s.line(Path()..moveTo(4, 32 + i * 13)..cubicTo(34, 8 + i * 13, 58, 58 + i * 13, 98, 24 + i * 13), 11, c.withValues(alpha: .85), 1);
    }
    s.canvas.restore();
    s.shape(star(28, 74, 8), sunshine, shade: 0, line: 1.8);
    s.shape(star(74, 78, 6), sunshine, shade: 0, line: 1.6);
  },
  'ui/iceDragon': (s) {
    s.shape(rrect(8, 8, 84, 84, 22), const Color(0xFFCDE8F8));
    for (final (x, d) in [(36.0, -8.0), (60.0, 6.0)]) {
      s.shape(blob([Offset(x - 8, 34), Offset(x + d, 6), Offset(x + 9, 32)]), snow, shade: 2);
    }
    s.shape(blob(const [Offset(16, 42), Offset(18, 74), Offset(46, 86), Offset(80, 78), Offset(88, 58), Offset(66, 32), Offset(38, 26)]), const Color(0xFF86CDEB));
    for (final x in [38.0, 60.0]) {
      s.shape(oval(x, 50, 15, 20), snow, shade: 0, line: 2.2);
      s.canvas.drawOval(Rect.fromCenter(center: Offset(x + 2, 51), width: 9, height: 13), Paint()..color = ink);
    }
    s.stroke([const Offset(44, 70), const Offset(58, 78), const Offset(74, 67)], width: 3);
  },
  'ui/icicleStorm': (s) {
    s.shape(rrect(8, 8, 84, 84, 22), const Color(0xFFB9C9EA));
    for (final (x, h) in [(28.0, 40.0), (50.0, 52.0), (72.0, 38.0)]) {
      s.shape(blob([Offset(x - 10, 38), Offset(x + 10, 38), Offset(x + 5, 38 + h * .6), Offset(x, 40 + h), Offset(x - 5, 38 + h * .6)]), const Color(0xFFDDF3FD), shade: 3, line: 2.4);
    }
    final p = [circle(32, 32, 15), circle(52, 26, 18), circle(70, 33, 14), rrect(18, 30, 66, 17, 8)].reduce((a, b) => Path.combine(PathOperation.union, a, b));
    s.shape(p, snow, shade: 4);
  },
};

Path _heart(double x, double y, double r) => Path()
  ..moveTo(x, y + r * .95)
  ..cubicTo(x - r * 1.6, y - r * .1, x - r * .8, y - r * 1.25, x, y - r * .4)
  ..cubicTo(x + r * .8, y - r * 1.25, x + r * 1.6, y - r * .1, x, y + r * .95)
  ..close();

Future<void> renderIcon(String name) => render(name, 192, 192, (c) {
  c.scale(1.92);
  icons[name]!(Sketch(c, name.length * 5, lineWidth: 3.4));
});

/// Launcher icon: Pip in front of a snowy sky. [layer] splits Android's
/// adaptive icon into background and foreground.
Future<void> renderAppIcon(String name, {bool background = true, bool pip = true, double scale = 1}) =>
    render(name, 1024, 1024, (c) {
      final s = Sketch(c, 8, lineWidth: 10);
      if (background) {
        const r = Rect.fromLTWH(0, 0, 1024, 1024);
        c.drawRect(r, Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, 1024), const [Color(0xFF6CC4F0), Color(0xFFD6F0FB)]));
        s.crayon(r, sky, strength: .9, gap: 16);
        for (final (x, y, rad) in [(120.0, 170.0, 26.0), (880.0, 130.0, 34.0), (930.0, 460.0, 22.0), (80.0, 520.0, 30.0), (520.0, 70.0, 18.0)]) {
          c.drawCircle(Offset(x, y), rad, Paint()..color = snow);
        }
        s.shape(oval(512, 1080, 1500, 440), snow, shade: 0);
      }
      if (pip) {
        c..save()..translate(512, 512)..scale(scale)..translate(-24, 440)..scale(5.2);
        final pose = Pose()..armF = -20..ball = 13..mouth = Mouth.open..tilt = 4;
        drawFighter(c, looks.first, pose, 3);
        c.restore();
      }
    });
