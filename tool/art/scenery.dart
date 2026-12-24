import 'dart:math' as math;
import 'dart:ui';

import 'package:snowball_fight/features/gameplay/game/world/scenery_layout.dart';

import 'fighters.dart' show star;
import 'sketch.dart';

const _w = SceneryLayout.layerWidth;

/// Middle and ground layers are drawn at this many pixels per world unit.
const midScale = 1.5;

class Mood {
  const Mood(this.id, this.skyTop, this.skyLow, this.far1, this.far2, this.pine, this.ground, this.shadow);
  final String id;
  final Color skyTop, skyLow, far1, far2, pine, ground, shadow;
}

const moods = [
  Mood('village', Color(0xFF8FD3F5), Color(0xFFFFF1D6), Color(0xFFC9E6F5), Color(0xFFB3DCEB), Color(0xFF7CC4A4), snow, Color(0xFFCBE6F5)),
  Mood('forest', Color(0xFFA9DCEB), Color(0xFFE9F7E4), Color(0xFFBFE3DC), Color(0xFFA2D3C6), Color(0xFF5FAE94), Color(0xFFFAFDF6), Color(0xFFC2E4DD)),
  Mood('bay', Color(0xFF9CC9F5), Color(0xFFFFDCD0), Color(0xFFCFD8F3), Color(0xFFB5CBEE), Color(0xFF79BFC0), Color(0xFFF7FCFF), Color(0xFFB9DDF4)),
  Mood('castle', Color(0xFFBBA9EE), Color(0xFFFFD9E8), Color(0xFFDACFF5), Color(0xFFC3B9EE), Color(0xFF8FB4D6), Color(0xFFFBF8FF), Color(0xFFD3CCF2)),
];

Future<void> renderSky(Mood m) => render('environments/${m.id}_sky', 1280, 720, (c) {
  final s = Sketch(c, m.id.hashCode & 0xffff);
  const r = Rect.fromLTWH(0, 0, 1280, 720);
  c.drawRect(r, Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, 620), [m.skyTop, m.skyLow]));
  // Watercolour blooms.
  for (var i = 0; i < 46; i++) {
    final at = Offset(s.rnd.nextDouble() * 1280, s.rnd.nextDouble() * 640);
    final rad = 60 + s.rnd.nextDouble() * 150;
    c.drawCircle(at, rad, Paint()
      ..color = (i.isEven ? const Color(0xFFFFFFFF) : m.skyTop).withValues(alpha: .07)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, i % 3 == 0 ? 3 : 24));
  }
  // Long crayon strokes.
  for (var i = 0; i < 520; i++) {
    final y = s.rnd.nextDouble() * 720, x = s.rnd.nextDouble() * 1280, l = 60 + s.rnd.nextDouble() * 200;
    c.drawLine(Offset(x, y), Offset(x + l, y - l * .12), Paint()
      ..strokeWidth = 2 + s.rnd.nextDouble() * 3
      ..strokeCap = StrokeCap.round
      ..color = (i.isEven ? const Color(0xFFFFFFFF) : darker(m.skyTop, .15)).withValues(alpha: .05 + s.rnd.nextDouble() * .06));
  }
  // A smiling low sun.
  c.drawCircle(const Offset(1060, 130), 90, Paint()..color = const Color(0x55FFF3C4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26));
  s.shape(circle(1060, 130, 46), const Color(0xFFFFEBA8), shade: 5, line: 2.4);
});

Future<void> renderFar(Mood m) => render('environments/${m.id}_far', _w.toInt(), SceneryLayout.farHeight.toInt(), (c) {
  final s = Sketch(c, 11 + m.id.length, lineWidth: 2);
  const h = SceneryLayout.farHeight;
  final jagged = m.id == 'bay' || m.id == 'castle';
  for (var layer = 0; layer < 2; layer++) {
    final col = layer == 0 ? m.far1 : m.far2;
    final base = h - 40.0 * layer;
    final n = jagged ? 9 : 7;
    for (var i = -1; i <= n; i++) {
      final cx = (i + .5 * layer) * _w / n + s.j(40);
      final top = base - (layer == 0 ? 210 : 130) - s.rnd.nextDouble() * 70;
      final half = _w / n * (.75 + s.rnd.nextDouble() * .25);
      final p = Path()..moveTo(cx - half, h + 10);
      if (jagged) {
        p..lineTo(cx - half * .45, top + 90)..lineTo(cx - half * .3, top + 78)..lineTo(cx, top)..lineTo(cx + half * .28, top + 66)..lineTo(cx + half * .42, top + 84);
      } else {
        p.cubicTo(cx - half * .5, top, cx + half * .5, top, cx + half, h + 10);
      }
      p..lineTo(cx + half, h + 10)..close();
      s.fill(p, col, gap: 9, shade: 10);
      s.outline(p, width: 1.8, );
      if (jagged) {
        s.fill(poly([Offset(cx, top + 2), Offset(cx - half * .18, top + 48), Offset(cx - half * .07, top + 38), Offset(cx + 4, top + 56), Offset(cx + half * .1, top + 36), Offset(cx + half * .19, top + 50)]), snow, shade: 0, hatch: .5);
      }
    }
  }
  // Distant pines keep the horizon lively.
  for (var i = 0; i < 46; i++) {
    final x = s.rnd.nextDouble() * _w;
    _pine(s, x, h + 4, 34 + s.rnd.nextDouble() * 34, mix(m.pine, m.far2, .55), simple: true);
  }
});

void _pine(Sketch s, double x, double base, double h, Color c, {bool simple = false}) {
  if (!simple) s.shape(rrect(x - h * .05, base - h * .18, h * .1, h * .2, 3), const Color(0xFFA57B60), shade: 2);
  final tiers = simple ? 2 : 3;
  for (var i = 0; i < tiers; i++) {
    final top = base - h + i * h * .24;
    final w = h * (.24 + i * .11);
    final low = top + h * (.36 + i * .02);
    final p = Path()
      ..moveTo(x, top)
      ..quadraticBezierTo(x + w * .3, low - h * .1, x + w, low)
      ..quadraticBezierTo(x + w * .5, low + h * .045, x, low - h * .005)
      ..quadraticBezierTo(x - w * .5, low + h * .045, x - w, low)
      ..quadraticBezierTo(x - w * .3, low - h * .1, x, top)
      ..close();
    s.shape(p, i.isEven ? c : darker(c, .06), shade: simple ? 2 : 6, line: simple ? 1.4 : null);
    if (!simple) {
      final cap = Path()
        ..moveTo(x, top - 1)
        ..quadraticBezierTo(x + w * .26, top + h * .15, x + w * .52, top + h * .22)
        ..quadraticBezierTo(x + w * .3, top + h * .2, x + w * .16, top + h * .27)
        ..quadraticBezierTo(x, top + h * .18, x - w * .2, top + h * .25)
        ..quadraticBezierTo(x - w * .3, top + h * .19, x - w * .5, top + h * .21)
        ..quadraticBezierTo(x - w * .22, top + h * .13, x, top - 1)
        ..close();
      s.shape(cap, snow, shade: 2, hatch: .4, line: 1.8);
    }
  }
}

void _cottage(Sketch s, double x, double w, double wall, int i) {
  const base = SceneryLayout.midHeight;
  final walls = [const Color(0xFFFFD6B0), const Color(0xFFF7B9A8), const Color(0xFFCFE3B8), const Color(0xFFFFE3A3), const Color(0xFFD5C6F0)];
  final roofs = [coral, const Color(0xFF7FB6E6), const Color(0xFFE88F7C), const Color(0xFF9A86D8), const Color(0xFF63BFA0)];
  s.shape(rrect(x + w * .68, base - wall - 88, 26, 60, 3), const Color(0xFFD98B75));
  s.snowCap(x + w * .68 - 4, x + w * .68 + 30, base - wall - 86, 12, drip: 4);
  for (var p = 0; p < 3; p++) {
    s.canvas.drawCircle(Offset(x + w * .68 + 14 + p * 9, base - wall - 108 - p * 20), 9 + p * 4.0, Paint()..color = const Color(0x77FFFFFF));
  }
  s.shape(rrect(x, base - wall, w, wall + 20, 4), walls[i % 5]);
  for (final fx in [0.0, 1.0]) {
    s.stroke([Offset(x + 6 + fx * (w - 12), base - wall + 6), Offset(x + 6 + fx * (w - 12), base)], width: 5, color: const Color(0xFFB98565));
  }
  s.shape(poly([Offset(x - 24, base - wall + 6), Offset(x + w * .5, base - wall - 84), Offset(x + w + 24, base - wall + 6)]), roofs[i % 5]);
  final cap = Path()
    ..moveTo(x - 28, base - wall + 4)
    ..quadraticBezierTo(x + w * .2, base - wall - 46, x + w * .5, base - wall - 98)
    ..quadraticBezierTo(x + w * .8, base - wall - 46, x + w + 28, base - wall + 4)
    ..quadraticBezierTo(x + w * .92, base - wall - 4, x + w * .82, base - wall - 24)
    ..quadraticBezierTo(x + w * .74, base - wall - 14, x + w * .5, base - wall - 58)
    ..quadraticBezierTo(x + w * .3, base - wall - 20, x + w * .18, base - wall - 22)
    ..quadraticBezierTo(x + w * .06, base - wall + 4, x - 28, base - wall + 4)
    ..close();
  s.shape(cap, snow, shade: 4, hatch: .5);
  s.shape(circle(x + w * .5, base - wall - 26, 11), const Color(0xFFFFE9A6), shade: 0, line: 2.4);
  for (final fx in [.24, .76]) {
    final wx = x + w * fx, wy = base - wall * .55;
    s.shape(rrect(wx - 19, wy - 20, 38, 40, 5), const Color(0xFFFFE9A6), shade: 3);
    s.stroke([Offset(wx, wy - 18), Offset(wx, wy + 18)], width: 2.4);
    s.stroke([Offset(wx - 17, wy), Offset(wx + 17, wy)], width: 2.4);
    s.snowCap(wx - 23, wx + 23, wy + 21, 9, drip: 3);
  }
  final door = Path()..moveTo(x + w * .5 - 18, base + 8)..lineTo(x + w * .5 - 18, base - 44)..quadraticBezierTo(x + w * .5, base - 70, x + w * .5 + 18, base - 44)..lineTo(x + w * .5 + 18, base + 8)..close();
  s.shape(door, const Color(0xFFA9745A));
  s.shape(circle(x + w * .5, base - 38, 9), const Color(0xFF7CC4A4), shade: 1, line: 2);
  s.shape(circle(x + w * .5 + 11, base - 16, 2.4), sunshine, shade: 0, line: 1.5);
}

void _igloo(Sketch s, double x, double w, double base) {
  final h = w * .55;
  Path dome(double l, double r, double top, double b) => Path()..moveTo(l, b)..cubicTo(l, top - (b - top) * .33, r, top - (b - top) * .33, r, b)..close();
  s.shape(dome(x, x + w, base - h, base + 6), const Color(0xFFE3F3FC));
  for (var i = 1; i <= 3; i++) {
    final y = base - h * i / 4, half = w * .5 * math.sqrt(math.max(0, 1 - math.pow(i / 4.1, 2)));
    s.stroke([Offset(x + w / 2 - half, y), Offset(x + w / 2, y - 7), Offset(x + w / 2 + half, y)], width: 1.8, color: const Color(0xFF8FB9D6));
    for (var j = -2; j <= 2; j++) {
      final bx = x + w / 2 + (j + (i.isEven ? .5 : 0)) * half * .42;
      s.stroke([Offset(bx, y - 5), Offset(bx, y + h / 4 - 8)], width: 1.6, color: const Color(0xFF8FB9D6));
    }
  }
  s.shape(dome(x + w * .3, x + w * .7, base - h * .52, base + 6), const Color(0xFFCDE8F8));
  s.shape(dome(x + w * .37, x + w * .63, base - h * .37, base + 6), const Color(0xFF55749C), shade: 0);
}

void _tower(Sketch s, double x, double w, double h, Color c, Color roof, {bool flag = true}) {
  const base = SceneryLayout.midHeight;
  s.shape(rrect(x - w / 2, base - h, w, h + 20, 4), c);
  for (var i = 0; i < (h / 30).floor(); i++) {
    final y = base - 14 - i * 30.0, bx = x - w * .28 + (i * 37 % 60) / 60 * w * .42;
    s.stroke([Offset(bx, y), Offset(bx + 15, y)], width: 2, color: darker(c, .3));
  }
  s.shape(rrect(x - w * .6, base - h - 12, w * 1.2, 22, 5), lighter(c, .4));
  s.shape(poly([Offset(x - w * .68, base - h - 10), Offset(x, base - h - w * 1.25), Offset(x + w * .68, base - h - 10)]), roof);
  s.shape(blob([Offset(x, base - h - w * 1.3), Offset(x + w * .24, base - h - w * .74), Offset(x + w * .08, base - h - w * .82), Offset(x - w * .08, base - h - w * .68), Offset(x - w * .26, base - h - w * .76)]), snow, shade: 2, line: 2);
  if (flag) {
    final top = base - h - w * 1.25;
    s.stroke([Offset(x, top), Offset(x, top - 30)], width: 2.6);
    s.shape(poly([Offset(x + 1, top - 30), Offset(x + 28, top - 21), Offset(x + 1, top - 12)]), coral, shade: 1, line: 2);
  }
}

void _window(Sketch s, double x, double y) {
  final p = Path()..moveTo(x - 12, y + 18)..lineTo(x - 12, y - 4)..quadraticBezierTo(x, y - 24, x + 12, y - 4)..lineTo(x + 12, y + 18)..close();
  s.shape(p, const Color(0xFFFFE9A6), shade: 2);
  s.stroke([Offset(x, y - 12), Offset(x, y + 16)], width: 2);
}

Future<void> renderMid(Mood m) => render('environments/${m.id}_mid', (_w * midScale).toInt(), (SceneryLayout.midHeight * midScale).toInt(), (c) {
  c.scale(midScale);
  final s = Sketch(c, 77 + m.id.length, lineWidth: 2.6);
  const base = SceneryLayout.midHeight;
  void hill(double cx, double half, double h) => s.shape(
    Path()..moveTo(cx - half, base + 20)..cubicTo(cx - half * .5, base - h * 1.33, cx + half * .5, base - h * 1.33, cx + half, base + 20)..close(),
    mix(m.ground, m.shadow, .45), shade: 8, line: 2);
  for (var i = 0; i < 8; i++) {
    hill(i * _w / 7 + s.j(60), 260, 60 + s.rnd.nextDouble() * 40);
  }
  switch (m.id) {
    case 'village':
      for (final x in [70.0, 455.0, 880.0, 940.0, 1290.0, 1770.0, 2190.0, 2290.0]) {
        _pine(s, x + s.j(12), base, 170 + s.rnd.nextDouble() * 70, m.pine);
      }
      for (final (i, (x, w, h)) in SceneryLayout.cottages.indexed) {
        _cottage(s, x, w, h, i);
      }
      // String lights between the houses.
      for (var i = 0; i < SceneryLayout.cottages.length - 1; i++) {
        final (x0, w0, _) = SceneryLayout.cottages[i];
        final (x1, _, _) = SceneryLayout.cottages[i + 1];
        final a = Offset(x0 + w0 + 6, base - 128), b = Offset(x1 - 6, base - 128);
        s.stroke([a, Offset((a.dx + b.dx) / 2, base - 80), b], width: 1.8);
        for (var k = 1; k < 7; k++) {
          final t = k / 7, y = base - 128 + 48 * 2 * t * (1 - t);
          s.shape(circle(lerpDouble(a.dx, b.dx, t)!, y + 5, 5), [coral, sunshine, mint, sky][k % 4], shade: 0, line: 1.6);
        }
      }
    case 'forest':
      for (var i = 0; i < 30; i++) {
        _pine(s, i * _w / 29 + s.j(26), base - (i % 3) * 8, 190 + s.rnd.nextDouble() * 150, i % 3 == 0 ? lighter(m.pine, .18) : m.pine);
      }
      for (final x in [420.0, 1220.0, 1960.0]) {
        // Frozen pond with a little wooden bridge.
        s.shape(oval(x, base - 6, 330, 44), const Color(0xFFBDE6F5), shade: 5);
        s.stroke([Offset(x - 90, base - 8), Offset(x - 40, base - 12)], width: 2, color: snow);
        s.stroke([Offset(x + 40, base - 2), Offset(x + 100, base - 6)], width: 2, color: snow);
        s.line(Path()..moveTo(x - 110, base - 4)..quadraticBezierTo(x, base - 74, x + 110, base - 4), 17, ink, .4);
        s.line(Path()..moveTo(x - 110, base - 4)..quadraticBezierTo(x, base - 74, x + 110, base - 4), 12, const Color(0xFFC08D69), .4);
        s.line(Path()..moveTo(x - 104, base - 40)..quadraticBezierTo(x, base - 108, x + 104, base - 40), 5, const Color(0xFF9A6B52), .4);
        for (var k = -3; k <= 3; k++) {
          final y = base - 39 + k * k * 3.4;
          s.stroke([Offset(x + k * 30, y), Offset(x + k * 30, y - 35)], width: 4.5, color: const Color(0xFF9A6B52));
        }
      }
      for (final x in [700.0, 1580.0, 2220.0]) {
        // Bunnies watching the match.
        for (final d in [-6.0, 6.0]) {
          s.shape(oval(x + d, base - 52, 9, 28), snow, shade: 2, line: 2);
        }
        s.shape(oval(x, base - 12, 38, 34), snow, shade: 3, line: 2);
        s.shape(circle(x, base - 32, 15), snow, shade: 2, line: 2);
        for (final d in [-5.0, 5.0]) {
          s.canvas.drawCircle(Offset(x + d, base - 33), 2.3, Paint()..color = ink);
        }
        s.canvas.drawCircle(Offset(x, base - 28), 2, Paint()..color = coral);
      }
    case 'bay':
      s.shape(blob([const Offset(-40, base - 26), const Offset(600, base - 44), const Offset(1300, base - 30), const Offset(2000, base - 46), const Offset(2460, base - 28), const Offset(2460, base + 30), const Offset(-40, base + 30)]), const Color(0xFFA9DBF3), shade: 6);
      for (var i = 0; i < 40; i++) {
        final x = s.rnd.nextDouble() * _w, y = base - 26 + s.rnd.nextDouble() * 20;
        s.stroke([Offset(x, y), Offset(x + 30 + s.rnd.nextDouble() * 50, y - 2)], width: 2, color: const Color(0xFFE9F8FF));
      }
      for (final (x, w) in SceneryLayout.igloos) {
        _igloo(s, x, w, base - 12);
      }
      // Lighthouse.
      for (var i = 0; i < 5; i++) {
        final y = base - 26 - i * 36.0, w = 38 - i * 3.0;
        s.shape(poly([Offset(640 - w, y), Offset(640 + w, y), Offset(640 + w - 3, y - 36), Offset(640 - w + 3, y - 36)]), i.isEven ? coral : snow);
      }
      s.shape(rrect(620, base - 240, 40, 34, 5), const Color(0xFFFFE9A6));
      s.shape(poly([const Offset(610, base - 238), const Offset(640, base - 272), const Offset(670, base - 238)]), const Color(0xFF7FB6E6));
      for (final x in [1130.0, 1700.0, 2250.0]) {
        _pine(s, x, base - 14, 150, m.pine);
      }
    case 'castle':
      const wall = Color(0xFFD9E6FA), roof = Color(0xFFA993E6);
      for (final x in [120.0, 380.0, 2050.0, 2310.0]) {
        _pine(s, x, base, 200, m.pine);
      }
      s.shape(rrect(700, base - 130, 1000, 150, 4), wall);
      for (var x = 700.0; x < 1700; x += 50) {
        s.shape(rrect(x, base - 154, 30, 28, 3), wall, shade: 3);
        s.snowCap(x - 2, x + 32, base - 152, 9, drip: 3);
      }
      _tower(s, 1060, 104, 205, lighter(wall, .2), roof);
      _tower(s, 1340, 104, 205, lighter(wall, .2), roof);
      _tower(s, 1200, 120, 215, wall, const Color(0xFF8C79D6), flag: false);
      _tower(s, 820, 96, 176, wall, roof);
      _tower(s, 1580, 96, 176, wall, roof);
      final gate = Path()..moveTo(1146, base + 10)..lineTo(1146, base - 74)..quadraticBezierTo(1200, base - 142, 1254, base - 74)..lineTo(1254, base + 10)..close();
      s.shape(gate, const Color(0xFF7FA6DC));
      for (var x = 1166.0; x < 1250; x += 17) {
        s.stroke([Offset(x, base - 92), Offset(x, base)], width: 3, color: const Color(0xFFE3F3FC));
      }
      for (final (x, y) in SceneryLayout.windows['castle']!) {
        _window(s, x, y);
      }
      for (final x in [540.0, 600.0, 1790.0, 1860.0]) {
        // Giant ice crystals.
        s.shape(poly([Offset(x - 22, base + 6), Offset(x - 28, base - 60), Offset(x - 2, base - 120), Offset(x + 24, base - 56), Offset(x + 20, base + 6)]), const Color(0xFFBFE6F8));
        s.stroke([Offset(x - 2, base - 116), Offset(x - 4, base)], width: 2, color: const Color(0xFF86BCE0));
      }
  }
});

Future<void> renderGround(Mood m) => render('environments/${m.id}_ground', (_w * midScale).toInt(), (SceneryLayout.groundHeight * midScale).toInt(), (c) {
  c.scale(midScale);
  final s = Sketch(c, 31 + m.id.length, lineWidth: 2.6);
  const h = SceneryLayout.groundHeight;
  final p = Path()..moveTo(-10, 18);
  for (var x = 0.0; x < _w + 60; x += 120) {
    p.quadraticBezierTo(x + 60, 8 + s.rnd.nextDouble() * 12, x + 120, 16 + s.j(4));
  }
  p..lineTo(_w + 80, h + 10)..lineTo(-10, h + 10)..close();
  s.shape(p, m.ground, shade: 0, hatch: .7);
  // Drifts: soft blue pencil hollows so the foreground is not a blank sheet.
  for (var i = 0; i < 70; i++) {
    final x = s.rnd.nextDouble() * _w, y = 52 + s.rnd.nextDouble() * 200, w = 60 + s.rnd.nextDouble() * 170;
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: w * .13), Paint()..color = m.shadow.withValues(alpha: .5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    s.stroke([Offset(x - w * .4, y), Offset(x, y - w * .07), Offset(x + w * .4, y)], width: 1.8, color: darker(m.shadow, .18).withValues(alpha: .7));
  }
  for (var i = 0; i < 60; i++) {
    final x = s.rnd.nextDouble() * _w, y = 60 + s.rnd.nextDouble() * 190;
    for (var k = 0; k < 3; k++) {
      c.drawLine(Offset(x, y) + Offset.fromDirection(k * math.pi / 3, 5), Offset(x, y) - Offset.fromDirection(k * math.pi / 3, 5), Paint()..color = sky.withValues(alpha: .45)..strokeWidth = 1.6);
    }
  }
});

Future<void> renderTree(Mood m) => render('environments/${m.id}_tree', 380, 540, (c) {
  c.scale(2);
  final s = Sketch(c, 5 + m.id.length, lineWidth: 2.8);
  if (m.id == 'castle') {
    for (final (x, w, h, col) in [(58.0, 34.0, 130.0, Color(0xFFCDBFF5)), (134.0, 32.0, 110.0, Color(0xFFBFE6F8)), (96.0, 48.0, 226.0, Color(0xFFD5EDFB))]) {
      s.shape(poly([Offset(x - w * .7, 262), Offset(x - w, 262 - h * .55), Offset(x, 262 - h), Offset(x + w, 262 - h * .5), Offset(x + w * .7, 262)]), col);
      s.stroke([Offset(x, 264 - h), Offset(x - w * .15, 258)], width: 2, color: const Color(0xFF9DB4E3));
      s.stroke([Offset(x + w * .3, 262 - h * .6), Offset(x + w * .3, 262 - h * .3)], width: 2, color: snow);
    }
  } else {
    _pine(s, 95, 264, 252, m.pine);
  }
  s.snowCap(30, 160, 264, 18, drip: 2);
});

Future<void> renderProps() async {
  Future<void> prop(String name, double w, double h, void Function(Sketch s, double w, double h) draw) =>
      render('environments/prop_$name', (w * 1.16 * 2.2).round(), (h * 1.18 * 2.2).round(), (c) {
        c..scale(2.2)..translate(w * .08, h * .12);
        draw(Sketch(c, name.length * 7, lineWidth: 2.8), w, h);
      });
  const wood = Color(0xFFC9966F);
  await Future.wait([
    prop('snowPile', 136, 62, (s, w, h) {
      s.shape(blob([Offset(-4, h), Offset(6, h * .4), Offset(w * .3, h * .02), Offset(w * .5, h * .2), Offset(w * .72, -h * .08), Offset(w * .98, h * .5), Offset(w + 4, h), Offset(w * .5, h * 1.06)]), snow, shade: 10);
      s.stroke([Offset(w * .22, h * .6), Offset(w * .32, h * .48), Offset(w * .44, h * .56)], width: 2, color: const Color(0xFF9CC7E0));
      s.stroke([Offset(w * .6, h * .7), Offset(w * .7, h * .58), Offset(w * .82, h * .66)], width: 2, color: const Color(0xFF9CC7E0));
    }),
    prop('fence', 124, 84, (s, w, h) {
      for (final y in [h * .38, h * .7]) {
        s.shape(rrect(0, y, w, 13, 4), darker(wood, .08), shade: 3);
      }
      for (var i = 0; i < 4; i++) {
        final x = 4 + i * (w - 28) / 3;
        s.shape(poly([Offset(x, h), Offset(x, 14), Offset(x + 10, 0), Offset(x + 20, 14), Offset(x + 20, h)]), wood);
        s.snowCap(x - 3, x + 23, 13, 17, drip: 5);
      }
    }),
    prop('snowman', 86, 126, (s, w, h) {
      s.stroke([Offset(w * .2, h * .5), Offset(-4, h * .34)], width: 4.5, color: const Color(0xFF8A5F49));
      s.stroke([Offset(w * .8, h * .5), Offset(w + 4, h * .36)], width: 4.5, color: const Color(0xFF8A5F49));
      s.shape(oval(w / 2, h - 28, 84, 60), snow, shade: 8);
      s.shape(oval(w / 2, h * .5, 60, 50), snow, shade: 7);
      s.shape(circle(w / 2, h * .25, 23), snow, shade: 5);
      s.shape(rrect(w * .24, h * .37, w * .52, 11, 5), coral, shade: 2);
      s.shape(blob([Offset(w * .3, h * .42), Offset(w * .22, h * .62), Offset(w * .36, h * .62), Offset(w * .42, h * .44)]), coral, shade: 2);
      s.shape(rrect(w * .27, -h * .02, w * .46, 7, 3), const Color(0xFF56749C), shade: 1);
      s.shape(rrect(w * .34, -h * .1, w * .32, 14, 4), const Color(0xFF56749C), shade: 2);
      for (final d in [-8.0, 8.0]) {
        s.canvas.drawCircle(Offset(w / 2 + d, h * .22), 3, Paint()..color = ink);
      }
      s.shape(poly([Offset(w * .48, h * .25), Offset(w * .22, h * .29), Offset(w * .48, h * .3)]), const Color(0xFFFFA64F), shade: 0, line: 2);
      s.stroke([Offset(w * .42, h * .33), Offset(w * .52, h * .36), Offset(w * .62, h * .32)], width: 2);
      for (final y in [.48, .58]) {
        s.canvas.drawCircle(Offset(w / 2, h * y), 3, Paint()..color = ink);
      }
    }),
    prop('iceBlock', 100, 104, (s, w, h) {
      s.shape(rrect(0, h * .46, w, h * .54, 9), const Color(0xFFA5DAF3));
      s.shape(rrect(w * .1, 0, w * .8, h * .5, 9), const Color(0xFFBFE6F8));
      for (final (x, y) in [(w * .22, h * .12), (w * .14, h * .58), (w * .58, h * .62)]) {
        s.stroke([Offset(x, y + 15), Offset(x + 13, y)], width: 4, color: snow);
        s.stroke([Offset(x + 10, y + 17), Offset(x + 18, y + 7)], width: 3, color: snow);
      }
      s.snowCap(w * .06, w * .94, 4, 14, drip: 9);
    }),
    prop('crate', 92, 88, (s, w, h) {
      s.shape(rrect(0, 0, w, h, 5), wood);
      for (final y in [.33, .66]) {
        s.stroke([Offset(5, h * y), Offset(w - 5, h * y)], width: 2, color: darker(wood, .4));
      }
      s.limb([Offset(12, h - 12), Offset(w - 12, 14)], 9, lighter(wood, .2));
      s.outline(rrect(5, 5, w - 10, h - 10, 4), width: 2);
      s.snowCap(-4, w + 4, 5, 15, drip: 10);
    }),
    prop('stump', 92, 64, (s, w, h) {
      s.shape(blob([Offset(8, 8), Offset(8, h * .6), Offset(-4, h), Offset(w * .3, h * .98), Offset(w * .7, h * .98), Offset(w + 4, h), Offset(w - 8, h * .6), Offset(w - 8, 8)]), const Color(0xFFA9795C));
      s.shape(oval(w / 2, 11, w * .84, 24), const Color(0xFFE8C49C), shade: 2);
      s.outline(oval(w / 2, 11, w * .5, 13), width: 1.8, color: const Color(0xFFB98565));
      s.outline(oval(w / 2, 11, w * .2, 5), width: 1.6, color: const Color(0xFFB98565));
      s.snowCap(w * .5, w * .96, 9, 11, drip: 8);
    }),
    prop('igloo', 176, 108, (s, w, h) => _igloo(s, 0, w, h - 4)),
    prop('platform', 230, 110, (s, w, h) {
      s.shape(poly([const Offset(0, 6), Offset(w, 6), Offset(w - 14, h * .6), Offset(w - 6, h), Offset(6, h), Offset(16, h * .55)]), const Color(0xFF9FD6F1));
      for (final x in [.2, .45, .72]) {
        s.stroke([Offset(w * x, h * .85), Offset(w * x + 26, h * .35)], width: 4, color: const Color(0xFFDDF3FD));
      }
      s.snowCap(-6, w + 6, 8, 16, drip: 13);
    }),
    render('environments/cloud', 420, 200, (c) {
      final s = Sketch(c, 3, lineWidth: 2);
      final p = [circle(110, 125, 58), circle(200, 88, 74), circle(300, 118, 62), rrect(60, 120, 300, 62, 31)].reduce((a, b) => Path.combine(PathOperation.union, a, b));
      s.shape(p, const Color(0xFFFFFFFF), shade: 9, hatch: .6, line: 2);
    }),
  ]);
}

Future<void> renderEffects() async {
  Future<void> ball(String name, Color col, [void Function(Sketch s)? extra]) => render('effects/ball_$name', 120, 120, (c) {
    final s = Sketch(c, name.length * 3, lineWidth: 4.5);
    s.shape(circle(60, 60, 48), col, shade: 11, hatch: .8);
    s.stroke([const Offset(38, 50), const Offset(46, 36), const Offset(62, 32)], width: 4, color: const Color(0xFFFFFFFF));
    extra?.call(s);
  });
  await Future.wait([
    ball('normal', snow),
    ball('mega', const Color(0xFFEAF6FD), (s) {
      s.canvas.drawCircle(const Offset(46, 60), 6, Paint()..color = ink);
      s.canvas.drawCircle(const Offset(74, 60), 6, Paint()..color = ink);
      s.stroke([const Offset(46, 76), const Offset(60, 86), const Offset(74, 76)], width: 4);
    }),
    ball('rapid', sunshine, (s) => s.shape(poly(const [Offset(66, 24), Offset(42, 64), Offset(58, 64), Offset(52, 96), Offset(80, 52), Offset(63, 52)]), coral, shade: 0, line: 3)),
    ball('sticky', mint, (s) {
      for (final (x, y, r) in [(42.0, 70.0, 8.0), (70.0, 48.0, 10.0), (72.0, 82.0, 7.0)]) {
        s.shape(circle(x, y, r), const Color(0xFF6CCBA4), shade: 1, line: 2.4);
      }
    }),
    ball('chill', const Color(0xFF8AD0F5), (s) => _flake(s, 60, 60, 30, snow, 5)),
    render('effects/ball_rainbow', 120, 120, (c) {
      final s = Sketch(c, 21, lineWidth: 4.5);
      c..save()..clipPath(circle(60, 60, 48));
      for (final (i, col) in [coral, const Color(0xFFFFC27A), sunshine, mint, sky, lavender].indexed) {
        s.fill(circle(40, 104, 100.0 - i * 16), col, shade: 0);
      }
      c.restore();
      s.outline(circle(60, 60, 48));
      s.stroke([const Offset(38, 44), const Offset(48, 32), const Offset(64, 28)], width: 4, color: const Color(0xFFFFFFFF));
    }),
    render('effects/icicle', 100, 240, (c) {
      final s = Sketch(c, 9, lineWidth: 4);
      s.shape(blob(const [Offset(14, 12), Offset(86, 12), Offset(80, 90), Offset(58, 190), Offset(50, 236), Offset(42, 190), Offset(20, 90)]), const Color(0xFFA9DDF6), shade: 9);
      s.stroke([const Offset(34, 34), const Offset(38, 110)], width: 6, color: snow);
    }),
    render('effects/storm_cloud', 620, 280, (c) {
      final s = Sketch(c, 12, lineWidth: 3.4);
      final p = [circle(140, 160, 84), circle(280, 116, 104), circle(430, 142, 96), circle(520, 180, 66), rrect(70, 160, 500, 90, 45)].reduce((a, b) => Path.combine(PathOperation.union, a, b));
      s.shape(p, const Color(0xFFB9C9EA), shade: 14);
      for (final x in [270.0, 360.0]) {
        s.stroke([Offset(x - 16, 160), Offset(x, 146), Offset(x + 16, 160)], width: 5);
      }
      s.shape(oval(315, 188, 26, 20), const Color(0xFF8A9CCB), shade: 0);
    }),
    render('effects/frost', 200, 280, (c) {
      final s = Sketch(c, 14, lineWidth: 3.4);
      final p = blob(const [Offset(20, 40), Offset(70, 8), Offset(140, 12), Offset(186, 60), Offset(190, 180), Offset(180, 268), Offset(20, 270), Offset(8, 170)]);
      c.drawPath(p, Paint()..color = const Color(0x7799DAF7));
      s.outline(p, color: const Color(0xCC5DA9D6));
      for (final (x, y, l) in [(48.0, 60.0, 46.0), (70.0, 54.0, 24.0), (140.0, 200.0, 38.0)]) {
        s.stroke([Offset(x, y + l), Offset(x + l * .5, y)], width: 7, color: const Color(0xCCFFFFFF));
      }
      _flake(s, 146, 84, 19, const Color(0xDDFFFFFF), 4);
      _flake(s, 52, 200, 15, const Color(0xDDFFFFFF), 4);
    }, grain: false),
    render('effects/shield', 260, 320, (c) {
      final s = Sketch(c, 15, lineWidth: 5);
      final p = oval(130, 160, 240, 300);
      c.drawPath(p, Paint()..shader = Gradient.radial(const Offset(130, 160), 160, const [Color(0x10FFE28A), Color(0x22FFE28A), Color(0x99FFE28A)], const [0, .6, 1]));
      s.outline(p, color: const Color(0xCCF2B84B), width: 4);
      s.stroke([const Offset(44, 110), const Offset(62, 62), const Offset(100, 34)], width: 8, color: const Color(0xDDFFFFFF));
    }, grain: false),
    render('effects/aurora', 1200, 380, (c) {
      final r = math.Random(4);
      for (final (i, col) in [mint, sky, lavender, coral, mint].indexed) {
        for (var x = 0.0; x < 1200; x += 7) {
          final top = 40 + i * 28 + math.sin(x / 130 + i * 1.4) * 38 + math.sin(x / 47 + i) * 9;
          final len = 120 + r.nextDouble() * 90;
          final fade = math.sin(x / 1200 * math.pi).clamp(0.0, 1.0);
          c.drawLine(Offset(x, top), Offset(x + 14, top + len), Paint()
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round
            ..shader = Gradient.linear(Offset(x, top), Offset(x, top + len), [col.withValues(alpha: .0), col.withValues(alpha: .55 * fade), col.withValues(alpha: 0)], const [0, .25, 1]));
        }
      }
    }),
    render('effects/dragon', 520 * 4, 380, (c) {
      for (var i = 0; i < 4; i++) {
        c..save()..clipRect(Rect.fromLTWH(520.0 * i, 0, 520, 380))..translate(520.0 * i, 0);
        _dragon(Sketch(c, 40 + i, lineWidth: 4.4), i / 4);
        c.restore();
      }
    }),
  ]);
}

void _flake(Sketch s, double x, double y, double r, Color col, double w) {
  for (var k = 0; k < 6; k++) {
    final a = k * math.pi / 3 + .26, d = Offset(math.cos(a), math.sin(a)), o = Offset(x, y);
    s.stroke([o, o + d * r], width: w, color: col);
    for (final side in [-1, 1]) {
      s.stroke([o + d * r * .55, o + d * r * .55 + Offset.fromDirection(a + side * .8, r * .34)], width: w * .75, color: col);
    }
  }
}

void flake(Sketch s, double x, double y, double r, Color col, double w) => _flake(s, x, y, r, col, w);

/// A chubby, smiling dragon flying right. [t] runs through one wing beat.
void _dragon(Sketch s, double t) {
  const body = Color(0xFF9ADBF2), belly = Color(0xFFEFFAFF), wing = Color(0xFFCDBFF5);
  final flap = math.sin(t * math.pi * 2), sway = math.cos(t * math.pi * 2) * 12;
  s.limb([const Offset(180, 220), Offset(110, 262 + sway), Offset(48, 214 - sway)], 34, body);
  s.shape(poly([Offset(56, 232 - sway), Offset(8, 214 - sway), Offset(30, 184 - sway), Offset(62, 196 - sway)]), wing, shade: 4);
  final tip = 60 - flap * 62;
  Path wingAt(double dx) => Path()
    ..moveTo(210 + dx, 170)
    ..quadraticBezierTo(170 + dx, tip + 40, 110 + dx, tip)
    ..quadraticBezierTo(126 + dx, tip + 50, 118 + dx, tip + 84)
    ..quadraticBezierTo(156 + dx, tip + 70, 170 + dx, tip + 112)
    ..quadraticBezierTo(210 + dx, tip + 96, 270 + dx, 176)
    ..close();
  s.shape(wingAt(58), darker(wing, .12));
  s.shape(blob(const [Offset(150, 170), Offset(160, 262), Offset(250, 292), Offset(338, 250), Offset(350, 170), Offset(250, 140)]), body, shade: 12);
  s.fill(blob(const [Offset(206, 236), Offset(236, 284), Offset(300, 272), Offset(334, 226), Offset(270, 220)]), belly, shade: 0);
  for (final x in [196.0, 286.0]) {
    s.shape(oval(x, 288, 40, 30), body, shade: 4);
  }
  s.limb([const Offset(320, 210), const Offset(360, 190), const Offset(384, 160)], 54, body);
  s.shape(wingAt(0), wing);
  for (final (x, y) in [(300.0, 140.0), (262.0, 134.0), (222.0, 140.0)]) {
    s.shape(poly([Offset(x - 13, y + 12), Offset(x, y - 16), Offset(x + 13, y + 10)]), snow, shade: 2);
  }
  for (final (x, d) in [(372.0, -14.0), (412.0, 10.0)]) {
    s.shape(blob([Offset(x - 10, 74), Offset(x + d, 22), Offset(x + 12, 72)]), snow, shade: 3);
  }
  s.shape(blob(const [Offset(338, 84), Offset(336, 152), Offset(386, 178), Offset(452, 170), Offset(484, 134), Offset(440, 82), Offset(390, 58)]), body, shade: 9);
  s.fill(blob(const [Offset(404, 142), Offset(412, 170), Offset(456, 166), Offset(480, 136), Offset(440, 126)]), belly, shade: 0);
  for (final x in [394.0, 432.0]) {
    s.shape(oval(x, 104, 28, 36), const Color(0xFFFFFFFF), shade: 0, hatch: 0, line: 3);
    s.canvas.drawOval(Rect.fromCenter(center: Offset(x + 4, 106), width: 18, height: 25), Paint()..color = ink);
    s.canvas.drawCircle(Offset(x + 1, 99), 5, Paint()..color = const Color(0xFFFFFFFF));
  }
  s.canvas.drawOval(Rect.fromCenter(center: const Offset(376, 134), width: 24, height: 15), Paint()..color = const Color(0x88FF8A80));
  s.stroke([const Offset(410, 148), const Offset(436, 166), const Offset(464, 144)], width: 4);
  s.canvas.drawCircle(const Offset(466, 122), 3, Paint()..color = ink);
  _flake(s, 500, 176, 12, snow, 4);
}

Path starPath(double x, double y, double r) => star(x, y, r);
