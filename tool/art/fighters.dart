import 'dart:math' as math;
import 'dart:ui';

import 'package:snowball_fight/features/gameplay/game/animation/fighter_anim.dart';

import 'sketch.dart';

enum Species { kid, cub, fox, penguin, goon }

enum Eyes { open, blink, happy, sad, wide, dizzy, focus }

enum Mouth { smile, open, small, frown, oh, grin }

class Look {
  const Look(this.id, this.species, {required this.skin, required this.coat, required this.hat, required this.scarf, required this.mitt, this.hair = const Color(0xFF8A5A44), this.boss = false});
  final String id;
  final Species species;
  final Color skin, coat, hat, scarf, mitt, hair;
  final bool boss;
}

const looks = [
  Look('pip', Species.kid, skin: Color(0xFFFFD9BF), coat: Color(0xFFF4776B), hat: Color(0xFF4FA8DC), scarf: sunshine, mitt: Color(0xFF5CC2A0)),
  Look('poppy', Species.kid, skin: Color(0xFFC98F68), coat: Color(0xFFA48BE0), hat: Color(0xFFFF9F91), scarf: mint, mitt: sunshine, hair: Color(0xFF4A3228)),
  Look('moss', Species.kid, skin: Color(0xFFF2C39B), coat: Color(0xFF5CC2A0), hat: Color(0xFFFFC95C), scarf: coral, mitt: Color(0xFF4FA8DC), hair: Color(0xFFD9803F)),
  Look('cub', Species.cub, skin: Color(0xFFD9B08C), coat: Color(0xFF7DB8E8), hat: Color(0xFFF08A7D), scarf: sunshine, mitt: Color(0xFFD9B08C)),
  Look('fox', Species.fox, skin: Color(0xFFF7A668), coat: Color(0xFF8FA6E8), hat: mint, scarf: Color(0xFF6FD0C4), mitt: Color(0xFF6B5560)),
  Look('penguin', Species.penguin, skin: Color(0xFF56749C), coat: Color(0xFF56749C), hat: coral, scarf: Color(0xFFF4776B), mitt: Color(0xFF56749C)),
  Look('goon', Species.goon, skin: Color(0xFF9ADBF2), coat: Color(0xFF9ADBF2), hat: lavender, scarf: Color(0xFFB49AE8), mitt: Color(0xFF6FBFE3)),
  Look('boss_cub', Species.cub, skin: Color(0xFFB98A66), coat: Color(0xFFF4776B), hat: sunshine, scarf: mint, mitt: Color(0xFFB98A66), boss: true),
  Look('boss_fox', Species.fox, skin: Color(0xFFF08F56), coat: Color(0xFFB49AE8), hat: sunshine, scarf: coral, mitt: Color(0xFF6B5560), boss: true),
  Look('boss_penguin', Species.penguin, skin: Color(0xFF3F5F8C), coat: Color(0xFF3F5F8C), hat: snow, scarf: sunshine, mitt: Color(0xFF3F5F8C), boss: true),
  Look('boss_goon', Species.goon, skin: Color(0xFF7FCBEB), coat: Color(0xFF7FCBEB), hat: sunshine, scarf: Color(0xFFF4776B), mitt: Color(0xFF55AEDB), boss: true),
];

class Pose {
  double dy = 0, lean = 0, sx = 1, sy = 1, tilt = 0, dx = 0;
  double footF = 0, footB = 0, liftF = 0, liftB = 0;

  /// Arm angles in degrees: 0 points right, 90 straight down, -90 up.
  double armF = 70, armB = 110;
  Eyes eyes = Eyes.open;
  Mouth mouth = Mouth.smile;
  double ball = 0;
  bool stars = false, sit = false, sparkle = false;
}

double _s(double t) => math.sin(t * math.pi * 2);

Pose poseFor(FighterAnim a, int i) {
  final p = Pose();
  final t = i / a.frames;
  final u = a.frames > 1 ? i / (a.frames - 1) : 0.0;
  switch (a) {
    case FighterAnim.idle:
      p..dy = -2 * (_s(t) + 1)..sy = 1 + .015 * _s(t)..armF = 68 + 5 * _s(t)..armB = 112 - 5 * _s(t);
      if (i == 4) p.eyes = Eyes.blink;
    case FighterAnim.walk:
      p..footF = 15 * _s(t)..footB = -15 * _s(t)
        ..liftF = math.max(0, 9 * _s(t + .25))..liftB = math.max(0, -9 * _s(t + .25))
        ..dy = -4 * _s(t * 2).abs()..lean = 4..armF = 80 - 38 * _s(t)..armB = 100 + 38 * _s(t);
    case FighterAnim.turn:
      p..sx = i == 0 ? .8 : .9..dy = -3..mouth = Mouth.small;
    case FighterAnim.prepare:
      p..dy = [5.0, 7.0, 0.0][i]..sy = [.94, .92, 1.0][i]..lean = [8.0, 6.0, -5.0][i]
        ..armF = [70.0, 55.0, -30.0][i]..armB = [75.0, 60.0, 110.0][i]
        ..ball = [0.0, 8.0, 12.0][i]..eyes = Eyes.focus..mouth = Mouth.small;
    case FighterAnim.aim:
      p..lean = -6..armF = -158 + 5.0 * i..armB = 20..ball = 12..dy = -1.0 * i..eyes = Eyes.focus..mouth = Mouth.grin..footF = 8..footB = -8;
    case FighterAnim.throwing:
      p..lean = [-12.0, 4.0, 15.0, 12.0][i]..armF = [-152.0, -42.0, 5.0, 42.0][i]..armB = [15.0, 60.0, 120.0, 130.0][i]
        ..ball = i < 2 ? 12 : 0..footF = [6.0, 12.0, 15.0, 12.0][i]..footB = [-8.0, -12.0, -15.0, -12.0][i]
        ..eyes = i < 2 ? Eyes.focus : Eyes.happy..mouth = Mouth.open;
    case FighterAnim.recoil:
      p..lean = [8.0, 3.0][i]..armF = 58..footF = 8..mouth = Mouth.grin;
    case FighterAnim.dodgeForward:
      p..lean = [18.0, 24.0, 8.0][i]..dy = [0.0, -14.0, 2.0][i]..sx = [1.0, 1.08, 1.04][i]..sy = [.94, .92, .95][i]
        ..armF = 150..armB = 165..footF = 14..footB = -16..liftB = 8..liftF = [0.0, 6.0, 0.0][i]..eyes = Eyes.focus..mouth = Mouth.oh;
    case FighterAnim.dodgeBack:
      p..lean = [-16.0, -22.0, -8.0][i]..dy = [0.0, -14.0, 2.0][i]..sy = [.94, .92, .95][i]
        ..armF = 10..armB = 30..footF = 16..footB = -12..liftF = 9..eyes = Eyes.wide..mouth = Mouth.oh;
    case FighterAnim.hit:
      p..lean = [-14.0, -9.0, -3.0][i]..sx = [.92, 1.05, 1.0][i]..sy = [1.05, .95, 1.0][i]..armF = [-20.0, 10.0, 50.0][i]..armB = [200.0, 170.0, 130.0][i]
        ..eyes = i == 2 ? Eyes.blink : Eyes.dizzy..mouth = Mouth.oh..tilt = [-10.0, 8.0, 0.0][i];
    case FighterAnim.slip:
      p..lean = [-18.0, -40.0, -30.0, -12.0, 0.0][i]..dy = [-6.0, -16.0, 6.0, 4.0, 0.0][i]..dx = [0.0, 10.0, 8.0, 3.0, 0.0][i]
        ..armF = [-35.0, -40.0, 20.0, 40.0, 60.0][i]..armB = [230.0, 250.0, 150.0, 130.0, 112.0][i]
        ..footF = [18.0, 26.0, 22.0, 10.0, 0.0][i]..liftF = [10.0, 22.0, 4.0, 0.0, 0.0][i]..footB = [4.0, 14.0, 12.0, 0.0, 0.0][i]..liftB = [0.0, 14.0, 2.0, 0.0, 0.0][i]
        ..sit = i == 2..eyes = i < 3 ? Eyes.dizzy : Eyes.blink..mouth = i < 3 ? Mouth.open : Mouth.smile..stars = i == 2 || i == 3;
    case FighterAnim.celebrate:
      final up = _s(t / 2).abs();
      p..dy = -10 * up..sy = 1 + .02 * up..armF = -32 - 14 * _s(t * 2)..armB = -148 + 14 * _s(t * 2)..eyes = Eyes.happy..mouth = Mouth.open
        ..liftF = 7 * up..liftB = 4 * up..tilt = 5 * _s(t)..sparkle = true;
    case FighterAnim.defeat:
      p..sit = i >= 2..dy = [0.0, 6.0, 12.0, 12.0, 11.0][i]..lean = [-12.0, -8.0, 0.0, 0.0, 0.0][i]..armF = [0.0, 40.0, 78.0, 82.0, 80.0][i]..armB = [180.0, 140.0, 102.0, 98.0, 100.0][i]
        ..eyes = i < 2 ? Eyes.dizzy : Eyes.sad..mouth = i < 2 ? Mouth.oh : Mouth.frown..stars = i >= 2..tilt = i >= 3 ? 5 : 0;
    case FighterAnim.special:
      p..dy = -8 * math.sin(u * math.pi)..armF = -38..armB = -142..eyes = i == 0 ? Eyes.focus : Eyes.happy..mouth = Mouth.open..sparkle = true..sy = 1.03;
    case FighterAnim.wave:
      p..armF = [-34.0, -48.0, -34.0, -20.0][i]..eyes = i == 2 ? Eyes.happy : Eyes.open..mouth = Mouth.open..tilt = 4..dy = -1.5 * (i % 2);
    case FighterAnim.confused:
      p..tilt = i == 0 ? -9 : 9..eyes = Eyes.dizzy..mouth = Mouth.small..armF = -10..armB = 110..stars = true;
  }
  return p;
}

/// Draws one fighter with its feet at the origin, facing right.
void drawFighter(Canvas c, Look k, Pose p, int seed) {
  final s = Sketch(c, seed);
  c.save();
  c.translate(p.dx, 0);
  final stocky = k.species == Species.goon || k.species == Species.penguin;
  final legC = switch (k.species) { Species.kid => const Color(0xFF6C86B8), Species.penguin => const Color(0xFFFFB65C), Species.goon => darker(k.skin, .12), _ => darker(k.skin, .1) };
  final bootC = switch (k.species) { Species.kid => const Color(0xFF9A6B52), Species.penguin => const Color(0xFFFFB65C), Species.goon => darker(k.skin, .2), _ => darker(k.skin, .25) };

  void foot(double x, double lift, bool front) {
    final hipX = front ? 11.0 : -11.0;
    final y = -lift;
    if (p.sit) {
      s.limb([Offset(hipX, -16), Offset(hipX + 20, -12)], 14, legC);
      s.shape(oval(hipX + 30, -14, 17, 24), bootC, shade: 3);
      return;
    }
    if (k.species != Species.penguin) s.limb([Offset(hipX, -30 + p.dy), Offset(hipX + x, y - 12)], 13, legC);
    s.shape(rrect(hipX + x - 12, y - 14, 28, 14, 7), bootC, shade: 3);
    if (k.species == Species.kid) {
      s.shape(rrect(hipX + x - 11, y - 19, 19, 7, 3.5), snow, shade: 0, line: 2.2);
    }
  }

  foot(p.footB, p.liftB, false);
  foot(p.footF, p.liftF, true);
  // Everything above the hips leans and squashes together.
  c.translate(0, -24 + p.dy);
  c.rotate(p.lean * math.pi / 180);
  c.scale(p.sx, p.sy);

  void arm(double deg, bool front) {
    final a = deg * math.pi / 180;
    final up = math.max(0.0, -math.sin(a));
    final back = front && deg < -95;
    final sh = Offset(back ? -8 : front ? 19 + 7 * up : -18 - 7 * up, -42);
    // Raised arms reach past the big head instead of covering the face.
    final len = back ? 52.0 : (stocky ? 33.0 : 31.0) + 24 * up;
    final hand = sh + Offset(math.cos(a), math.sin(a)) * len;
    final bend = sh + Offset(math.cos(a + .35), math.sin(a + .35)) * len * .55;
    if (front && p.ball > 0) {
      s.shape(circle(hand.dx + 5, hand.dy - 8, p.ball + 3), snow, shade: 4);
    }
    if (k.species == Species.penguin) {
      final d = Offset(math.cos(a), math.sin(a)), n = Offset(-d.dy, d.dx);
      s.shape(blob([sh - n * 11 - d * 6, sh + d * 26 - n * 10, hand + d * 9, sh + d * 26 + n * 9, sh + n * 11 - d * 6]), k.mitt, shade: 4);
      return;
    }
    s.limb([sh, bend, hand], k.species == Species.goon ? 18 : 15, k.species == Species.goon ? k.skin : k.coat);
    if (k.species == Species.kid) {
      final cuff = sh + (hand - sh) * .8;
      s.shape(circle(cuff.dx, cuff.dy, 9), snow, shade: 0, line: 2);
    }
    s.shape(circle(hand.dx, hand.dy, k.species == Species.goon ? 12 : 10.5), k.mitt, shade: 4);
    if (k.species == Species.kid) {
      final th = hand + Offset(math.cos(a - 1.2), math.sin(a - 1.2)) * 9;
      s.shape(circle(th.dx, th.dy, 5), k.mitt, shade: 1, line: 2.4);
    }
  }

  // Behind the body.
  if (k.boss) {
    s.shape(blob([const Offset(-14, -56), const Offset(-40, -34), const Offset(-52, 12), const Offset(-28, 18), const Offset(0, 14), const Offset(12, -40)]), k.scarf == mint ? const Color(0xFF5CC2A0) : darker(k.scarf, .08));
  }
  if (k.species == Species.fox) {
    final w = 6 * math.sin(seed * 1.7);
    s.shape(blob([const Offset(-12, 2), Offset(-44, 2 + w), Offset(-68, -26 + w), Offset(-62, -58 + w), Offset(-42, -40 + w), const Offset(-26, -20)]), k.skin);
    s.shape(blob([Offset(-66, -30 + w), Offset(-68, -58 + w), Offset(-52, -52 + w), Offset(-50, -36 + w)]), snow, shade: 3);
  }
  if (k.species == Species.kid) {
    s.shape(rrect(-42, -46, 26, 38, 10), const Color(0xFFFFC95C));
    s.shape(rrect(-42, -46, 26, 15, 7), const Color(0xFFE8A541), shade: 2);
  }
  arm(p.armB, false);

  // Body.
  switch (k.species) {
    case Species.penguin:
      s.shape(blob([const Offset(-26, -58), const Offset(-38, -14), const Offset(-28, 16), const Offset(28, 16), const Offset(38, -14), const Offset(26, -58)]), k.coat);
      s.fill(blob([const Offset(-12, -50), const Offset(-18, -12), const Offset(-10, 11), const Offset(22, 11), const Offset(31, -12), const Offset(21, -50)]), snow, shade: 4, hatch: .5);
    case Species.goon:
      s.shape(blob([const Offset(-30, -62), const Offset(-46, -18), const Offset(-32, 15), const Offset(32, 15), const Offset(46, -18), const Offset(30, -62)]), k.coat);
      s.fill(oval(9, -14, 40, 36), lighter(k.coat, .55), shade: 0, hatch: .6);
    default:
      s.shape(blob([const Offset(-20, -54), const Offset(-31, -20), const Offset(-29, 9), const Offset(29, 9), const Offset(31, -20), const Offset(20, -54)]), k.coat);
      if (k.species == Species.kid) {
        s.shape(rrect(-28, 0, 57, 9, 4.5), snow, shade: 2, line: 2.4);
        s.stroke([const Offset(8, -36), const Offset(9, -16), const Offset(8, 0)], width: 2);
        for (final y in [-28.0, -13.0]) {
          s.shape(circle(14, y, 3.2), sunshine, shade: 0, line: 1.8);
        }
      } else {
        s.fill(oval(9, -16, 30, 32), lighter(k.coat, .5), shade: 0, hatch: .5);
      }
  }
  // Scarf with a tail that flutters.
  final f = 5 * math.sin(seed * 2.1);
  s.shape(blob([const Offset(-16, -50), Offset(-34, -44 + f), Offset(-46, -32 + f), Offset(-38, -24 + f), Offset(-24, -34 + f * .5), const Offset(-10, -42)]), darker(k.scarf, .06), shade: 3);
  s.shape(rrect(-25, -58, 51, 15, 7.5), k.scarf, shade: 3);
  for (final x in [-14.0, 0.0, 14.0]) {
    s.stroke([Offset(x, -56), Offset(x + 2, -45)], width: 1.6, color: darker(k.scarf, .35));
  }

  // An arm drawn back for a throw goes behind the head.
  final armBehind = p.armF < -95;
  if (armBehind) arm(p.armF, true);
  _head(c, s, k, p, seed);
  if (!armBehind) arm(p.armF, true);
  c.restore();

  if (p.stars) {
    for (var i = 0; i < 3; i++) {
      final a = seed * .9 + i * 2.1;
      s.shape(star(6 + p.dx + p.lean * 1.4 + 44 * math.cos(a), -158 + p.dy + 10 * math.sin(a), 8.5), sunshine, shade: 0, line: 2);
    }
  }
  if (p.sparkle) {
    for (var i = 0; i < 4; i++) {
      final a = seed * .7 + i * 1.57;
      s.shape(star(70 * math.cos(a), -92 + 78 * math.sin(a) * .8, 6), i.isEven ? sunshine : ice, shade: 0, line: 1.8);
    }
  }
}

Path star(double x, double y, double r, {double inner = .48, double rot = -math.pi / 2}) => poly([
  for (var i = 0; i < 10; i++)
    Offset(x + math.cos(rot + i * math.pi / 5) * (i.isEven ? r : r * inner), y + math.sin(rot + i * math.pi / 5) * (i.isEven ? r : r * inner)),
]);

void _head(Canvas c, Sketch s, Look k, Pose p, int seed) {
  c.save();
  c.translate(3, -56);
  c.rotate(p.tilt * math.pi / 180);
  c.translate(0, -36);
  // Head centre is now the origin; radius is roughly 40.
  switch (k.species) {
    case Species.kid:
      if (k.id == 'poppy') {
        for (final x in [-38.0, 36.0]) {
          s.shape(circle(x, 14, 13), k.hair);
        }
      }
      s.shape(oval(0, 2, 84, 76), k.skin);
      s.shape(blob([const Offset(-40, -6), const Offset(-30, -24), const Offset(0, -26), const Offset(36, -20), const Offset(38, -8), const Offset(20, -13), const Offset(8, -6), const Offset(-10, -12), const Offset(-30, 4)]), k.hair, shade: 3, line: 2.4);
      // Knitted hat with ribs, brim and pompom.
      final hat = Path()..moveTo(-41, -13)..cubicTo(-42, -66, 42, -66, 41, -13)..close();
      s.shape(hat, k.hat);
      for (var i = -2; i <= 2; i++) {
        s.stroke([Offset(i * 15.0, -18), Offset(i * 14.0, -36), Offset(i * 8.0, -50)], width: 1.8, color: darker(k.hat, .3));
      }
      s.shape(rrect(-45, -24, 90, 16, 8), snow, shade: 3);
      s.shape(circle(0, -56, 12), snow, shade: 4);
    case Species.cub:
      for (final x in [-29.0, 27.0]) {
        s.shape(circle(x, -30, 15), k.skin);
        s.fill(circle(x + 1, -29, 8), lighter(coral, .3), shade: 0);
      }
      s.shape(oval(0, 0, 90, 78), k.skin);
      s.shape(oval(16, 15, 40, 28), lighter(k.skin, .65), shade: 2, line: 2.2);
      if (k.boss) {
        _crown(s, k.hat);
      } else {
        final hat = Path()..moveTo(-22, -34)..cubicTo(-18, -62, 26, -62, 26, -32)..close();
        s.shape(hat, k.hat);
        s.shape(rrect(-26, -39, 56, 11, 5), snow, shade: 2, line: 2.4);
        s.shape(circle(3, -58, 8), sunshine, shade: 2);
      }
    case Species.fox:
      for (final (x, d) in [(-26.0, -1.0), (26.0, 1.0)]) {
        s.shape(poly([Offset(x - 16, -20), Offset(x + d * 9, -64), Offset(x + 17, -18)]), k.skin);
        s.fill(poly([Offset(x - 7, -24), Offset(x + d * 7, -50), Offset(x + 9, -22)]), lighter(coral, .35), shade: 0);
      }
      s.shape(blob([const Offset(-40, -26), const Offset(-48, 12), const Offset(-18, 38), const Offset(24, 38), const Offset(56, 14), const Offset(42, -26), const Offset(0, -40)]), k.skin);
      s.fill(blob([const Offset(-20, 12), const Offset(-8, 34), const Offset(26, 34), const Offset(50, 16), const Offset(30, 4), const Offset(12, 12)]), snow, shade: 0, hatch: .6);
      if (k.boss) {
        _crown(s, k.hat);
        s.shape(circle(-30, 26, 5), sunshine, shade: 0, line: 2);
      } else {
        s.shape(rrect(-32, -33, 64, 12, 6), k.hat, shade: 2);
      }
    case Species.penguin:
      s.shape(oval(0, 0, 84, 80), k.skin);
      s.fill(blob([const Offset(-18, -18), const Offset(-22, 14), const Offset(-4, 34), const Offset(26, 34), const Offset(40, 14), const Offset(36, -18), const Offset(12, -12)]), snow, shade: 0, hatch: .6);
      if (k.boss) {
        s.shape(blob([const Offset(-44, -26), const Offset(-42, -58), const Offset(4, -66), const Offset(46, -56), const Offset(46, -28), const Offset(0, -24)]), snow);
        s.shape(blob([const Offset(-40, -28), const Offset(0, -34), const Offset(44, -28), const Offset(56, -18), const Offset(20, -16), const Offset(-36, -18)]), const Color(0xFF354B66), shade: 2);
        s.shape(star(6, -44, 11), sunshine, shade: 0, line: 2.2);
      } else {
        final band = Path()..addArc(const Rect.fromLTRB(-42, -50, 42, 40), math.pi * 1.05, math.pi * .9);
        s.line(band, 9, ink, .4);
        s.line(band, 5, k.hat, .2);
        for (final x in [-42.0, 42.0]) {
          s.shape(oval(x, -2, 18, 28), k.hat, shade: 3);
        }
      }
    case Species.goon:
      for (final (x, h) in [(-26.0, 22.0), (-9.0, 34.0), (9.0, 38.0), (27.0, 24.0)]) {
        s.shape(blob([Offset(x - 12, -24), Offset(x - 3, -34 - h * .7), Offset(x + 3, -34 - h), Offset(x + 9, -34 - h * .5), Offset(x + 12, -24)]), lighter(k.skin, .45), shade: 4);
      }
      s.shape(blob([const Offset(-44, -30), const Offset(-52, 12), const Offset(-28, 38), const Offset(28, 38), const Offset(52, 12), const Offset(44, -30)]), k.skin);
      if (k.boss) {
        s.shape(blob([const Offset(-38, 8), const Offset(-40, 38), const Offset(-16, 62), const Offset(8, 74), const Offset(32, 60), const Offset(48, 34), const Offset(44, 8), const Offset(26, 24), const Offset(6, 20), const Offset(-14, 24)]), snow);
        _crown(s, k.hat);
      }
  }
  _face(s, k, p);
  c.restore();
}

void _crown(Sketch s, Color c) {
  s.shape(poly(const [Offset(-26, -34), Offset(-31, -64), Offset(-13, -50), Offset(1, -72), Offset(15, -50), Offset(33, -64), Offset(28, -34)]), c);
  for (final (x, y, col) in [(-31.0, -65.0, coral), (1.0, -73.0, sky), (33.0, -65.0, coral)]) {
    s.shape(circle(x, y, 4.5), col, shade: 0, line: 2);
  }
}

void _face(Sketch s, Look k, Pose p) {
  // Features sit slightly right of centre, giving a three-quarter view.
  const cx = 12.0;
  final gap = k.species == Species.goon ? 19.0 : 17.0;
  final y = k.species == Species.kid ? 5.0 : -3.0;
  for (final side in [-1, 1]) {
    final x = cx + side * gap;
    switch (p.eyes) {
      case Eyes.open || Eyes.wide || Eyes.focus || Eyes.sad:
        final w = p.eyes == Eyes.wide ? 21.0 : 18.0, h = p.eyes == Eyes.wide ? 26.0 : 23.0;
        s.shape(oval(x, y, w, h), const Color(0xFFFFFFFF), shade: 0, hatch: 0, line: 2);
        final look = p.eyes == Eyes.sad ? const Offset(0, 4) : const Offset(2.5, 1);
        s.canvas.drawOval(Rect.fromCenter(center: Offset(x, y) + look, width: 12.5, height: 16), Paint()..color = ink);
        s.canvas.drawCircle(Offset(x - 1.5, y - 3.5) + look, 3.4, Paint()..color = const Color(0xFFFFFFFF));
        s.canvas.drawCircle(Offset(x + 2.5, y + 4) + look, 1.7, Paint()..color = const Color(0xCCFFFFFF));
        if (p.eyes == Eyes.focus) s.stroke([Offset(x - 9, y - 16 - side * 2), Offset(x + 9, y - 16 + side * 2)], width: 3);
        if (p.eyes == Eyes.sad) s.stroke([Offset(x - 8, y - 15 - side * 3), Offset(x + 8, y - 15 + side * 3)], width: 2.6);
      case Eyes.blink:
        s.stroke([Offset(x - 8, y), Offset(x, y + 6), Offset(x + 8, y)], width: 3);
      case Eyes.happy:
        s.stroke([Offset(x - 8, y + 3), Offset(x, y - 10), Offset(x + 8, y + 3)], width: 3.4);
      case Eyes.dizzy:
        final swirl = Path()..moveTo(x, y);
        for (var i = 1; i < 26; i++) {
          swirl.lineTo(x + math.cos(i * .55) * i * .38, y + math.sin(i * .55) * i * .42);
        }
        s.shape(circle(x, y, 10.5), const Color(0xFFFFFFFF), shade: 0, hatch: 0, line: 2);
        s.line(swirl, 2, ink, 0);
    }
    s.canvas.drawOval(Rect.fromCenter(center: Offset(x + (side < 0 ? -9 : 3), y + 17), width: 14, height: 10), Paint()..color = const Color(0x88FF8A80));
  }
  final my = switch (k.species) { Species.kid => 24.0, Species.goon => 20.0, Species.penguin => 14.0, _ => 20.0 };
  final mx = cx + (k.species == Species.fox ? 8 : k.species == Species.cub ? 5 : 0);
  if (k.species == Species.penguin) {
    final open = p.mouth == Mouth.open || p.mouth == Mouth.oh;
    if (open) s.shape(poly([Offset(mx - 8, my + 1), Offset(mx + 12, my + 1), Offset(mx + 5, my + 14)]), const Color(0xFFE8893F), shade: 0, line: 2.4);
    s.shape(blob([Offset(mx - 12, my), Offset(mx, my - 9), Offset(mx + 20, my), Offset(mx + 4, my + 6)]), const Color(0xFFFFB65C), shade: 2, line: 2.6);
    return;
  }
  if (k.species == Species.cub || k.species == Species.fox) {
    s.shape(oval(mx + (k.species == Species.fox ? 12 : 2), my - 11, 13, 9), ink, shade: 0, line: 1.5);
  }
  final m = Offset(mx, my + (k.species == Species.kid ? 0 : 3));
  switch (p.mouth) {
    case Mouth.smile:
      s.stroke([m + const Offset(-8, -2), m + const Offset(0, 8), m + const Offset(8, -2)], width: 2.8);
    case Mouth.small:
      s.stroke([m + const Offset(-4, 1), m + const Offset(0, 3), m + const Offset(4, 1)], width: 2.8);
    case Mouth.frown:
      s.stroke([m + const Offset(-7, 5), m + const Offset(0, -3), m + const Offset(7, 5)], width: 2.8);
    case Mouth.oh:
      s.shape(oval(m.dx, m.dy + 2, 10, 12), const Color(0xFFB4525A), shade: 0, line: 2.4);
    case Mouth.open || Mouth.grin:
      final d = p.mouth == Mouth.grin ? 9.0 : 14.0;
      final path = Path()..moveTo(m.dx - 11, m.dy - 3)..quadraticBezierTo(m.dx, m.dy + 1, m.dx + 11, m.dy - 3)..quadraticBezierTo(m.dx, m.dy + d * 1.7, m.dx - 11, m.dy - 3)..close();
      s.shape(path, const Color(0xFFB4525A), shade: 0, line: 2.4);
      if (p.mouth == Mouth.open) s.fill(oval(m.dx + 1, m.dy + 7, 9, 5), coral, shade: 0, hatch: 0);
  }
}

Future<void> renderFighterSheet(Look k) => render(
  'characters/${k.id}',
  (FighterSheet.cell * FighterSheet.columns).toInt(),
  (FighterSheet.cell * FighterSheet.rows).toInt(),
  (c) {
    for (final a in FighterAnim.values) {
      for (var i = 0; i < a.frames; i++) {
        final n = a.start + i;
        final cell = Rect.fromLTWH((n % FighterSheet.columns) * FighterSheet.cell, (n ~/ FighterSheet.columns) * FighterSheet.cell, FighterSheet.cell, FighterSheet.cell);
        c
          ..save()
          ..clipRect(cell.deflate(1))
          ..translate(cell.left + FighterSheet.pivotX, cell.top + FighterSheet.pivotY);
        drawFighter(c, k, poseFor(a, i), n + 1);
        c.restore();
      }
    }
  },
);
