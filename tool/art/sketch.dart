import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

const ink = Color(0xFF354B66);
const snow = Color(0xFFFFFDF5);
const ice = Color(0xFFB9E7FA);
const sky = Color(0xFF70C9F2);
const mint = Color(0xFFA8E6CF);
const lavender = Color(0xFFD8CCF5);
const coral = Color(0xFFFF9F91);
const sunshine = Color(0xFFFFE28A);

/// PNGs land here; tool/build_art.sh turns them into WebP assets.
final String outDir = Platform.environment['ART_OUT'] ?? 'build/art';

Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
Color darker(Color c, [double t = 0.22]) => mix(c, ink, t);
Color lighter(Color c, [double t = 0.35]) => mix(c, const Color(0xFFFFFFFF), t);

Path oval(double cx, double cy, double w, double h) =>
    Path()..addOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h));
Path circle(double cx, double cy, double r) => oval(cx, cy, r * 2, r * 2);
Path rrect(double l, double t, double w, double h, double r) => Path()
  ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r)));
Path poly(List<Offset> pts, {bool close = true}) => Path()..addPolygon(pts, close);

/// Smooth closed blob through [pts].
Path blob(List<Offset> pts) {
  final p = Path();
  Offset mid(int i) => (pts[i % pts.length] + pts[(i + 1) % pts.length]) / 2;
  p.moveTo(mid(0).dx, mid(0).dy);
  for (var i = 1; i <= pts.length; i++) {
    final c = pts[i % pts.length], m = mid(i);
    p.quadraticBezierTo(c.dx, c.dy, m.dx, m.dy);
  }
  return p..close();
}

/// Draws shapes the way a child's storybook artist would: crayon hatching
/// inside, wobbly double pencil lines outside.
class Sketch {
  Sketch(this.canvas, int seed, {this.lineWidth = 3.2}) : rnd = math.Random(seed);

  final Canvas canvas;
  final math.Random rnd;
  double lineWidth;

  double j(double a) => (rnd.nextDouble() * 2 - 1) * a;

  void shape(Path p, Color c, {double hatch = 1, double shade = 7, double? line, bool outline = true}) {
    fill(p, c, hatch: hatch, shade: shade);
    if (outline) this.outline(p, width: line);
  }

  void fill(Path p, Color c, {double hatch = 1, double shade = 7, double gap = 5}) {
    canvas.drawPath(p, Paint()..color = c);
    final b = p.getBounds();
    if (b.isEmpty) return;
    canvas.save();
    canvas.clipPath(p);
    if (shade > 0) {
      // Soft shadow on the lower right, highlight on the upper left.
      final big = Path()..addRect(b.inflate(40));
      canvas.drawPath(
        Path.combine(PathOperation.difference, big, p.shift(Offset(-shade * .7, -shade))),
        Paint()..color = darker(c, .3).withValues(alpha: .34),
      );
      canvas.drawPath(
        Path.combine(PathOperation.difference, big, p.shift(Offset(shade * .5, shade * .6))),
        Paint()..color = lighter(c, .8).withValues(alpha: .5),
      );
    }
    if (hatch > 0) crayon(b, c, strength: hatch, gap: gap);
    canvas.restore();
  }

  /// Diagonal crayon strokes over [b]; the caller clips.
  void crayon(Rect b, Color c, {double strength = 1, double gap = 5}) {
    final h = b.height;
    for (var x = b.left - h * .5; x < b.right + 6; x += gap) {
      final dark = rnd.nextBool();
      final paint = Paint()
        ..color = (dark ? darker(c, .35) : lighter(c, .75))
            .withValues(alpha: (.07 + rnd.nextDouble() * .15) * strength)
        ..strokeWidth = 1.6 + rnd.nextDouble() * 2.6
        ..strokeCap = StrokeCap.round;
      // Broken strokes read as crayon on rough paper.
      var t = rnd.nextDouble() * .2;
      while (t < 1) {
        final e = math.min(1.0, t + .25 + rnd.nextDouble() * .6);
        canvas.drawLine(
          Offset(x + h * .5 * (1 - t) + j(1), b.top + h * t),
          Offset(x + h * .5 * (1 - e) + j(1), b.top + h * e),
          paint,
        );
        t = e + .03 + rnd.nextDouble() * .08;
      }
    }
  }

  void outline(Path p, {double? width, Color color = ink}) {
    final w = width ?? lineWidth;
    line(p, w, color, .28 * w);
    line(p, w * .42, color.withValues(alpha: .5), .55 * w);
  }

  void line(Path p, double w, Color color, double wobble) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final m in p.computeMetrics()) {
      final n = math.max(3, (m.length / math.min(9, m.length / 26)).round());
      final pts = <Offset>[];
      final phase = rnd.nextDouble() * 9;
      for (var i = 0; i <= n; i++) {
        final t = m.getTangentForOffset(m.length * i / n)!;
        final normal = Offset(-t.vector.dy, t.vector.dx);
        // On closed shapes the wobble returns to its start, so ends meet.
        final k = m.isClosed && i == n ? 0 : i;
        final small = math.min(1.0, m.length / 120);
        final o = (math.sin(k * 1.3 + phase) + math.sin(k * .47 + phase * 2)) * wobble * .6 * small;
        pts.add(t.position + normal * o);
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length - 1; i++) {
        final mid = (pts[i] + pts[i + 1]) / 2;
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      path.lineTo(pts.last.dx, pts.last.dy);
      canvas.drawPath(path, paint);
    }
  }

  void stroke(List<Offset> pts, {double? width, Color color = ink}) {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 3) {
      p.quadraticBezierTo(pts[1].dx, pts[1].dy, pts[2].dx, pts[2].dy);
    } else {
      for (final o in pts.skip(1)) {
        p.lineTo(o.dx, o.dy);
      }
    }
    line(p, width ?? lineWidth, color, .25 * (width ?? lineWidth));
  }

  /// A limb: thick rounded stroke with an outline.
  void limb(List<Offset> pts, double width, Color c) {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 3) {
      p.quadraticBezierTo(pts[1].dx, pts[1].dy, pts[2].dx, pts[2].dy);
    } else {
      p.lineTo(pts.last.dx, pts.last.dy);
    }
    Paint s(double w, Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..color = c;
    canvas.drawPath(p, s(width + lineWidth * 1.9, ink));
    canvas.drawPath(p, s(width, c));
    canvas.drawPath(p.shift(const Offset(-1.5, -2)), s(width * .35, lighter(c, .5).withValues(alpha: .55)));
  }

  /// Uneven snow resting along the top of something.
  void snowCap(double l, double r, double y, double thick, {double drip = 8}) {
    final n = math.max(3, ((r - l) / 22).round());
    final p = Path()..moveTo(l, y);
    p.cubicTo(l + (r - l) * .2, y - thick, l + (r - l) * .8, y - thick, r, y);
    for (var i = n - 1; i >= 0; i--) {
      final x0 = l + (r - l) * (i + 1) / n, x1 = l + (r - l) * i / n;
      p.quadraticBezierTo((x0 + x1) / 2, y + drip * (.6 + rnd.nextDouble()), x1, y + (i == 0 ? 0 : j(2)));
    }
    shape(p..close(), snow, shade: 4, hatch: .5, line: lineWidth * .8);
  }
}

Image? _grain;

/// Paper tooth, applied only where something is already drawn.
Future<Image> _grainImage() async {
  if (_grain != null) return _grain!;
  const n = 256;
  final r = math.Random(5);
  final px = Uint8List(n * n * 4);
  for (var i = 0; i < n * n; i++) {
    final v = r.nextDouble();
    final dark = v < .5;
    final a = (math.pow((v - .5).abs() * 2, 3) * 34).round();
    final c = dark ? 40 : 255;
    // Raw pixels are premultiplied.
    px[i * 4] = px[i * 4 + 1] = px[i * 4 + 2] = c * a ~/ 255;
    px[i * 4 + 3] = a;
  }
  final buffer = await ImmutableBuffer.fromUint8List(px);
  final codec = await ImageDescriptor.raw(buffer, width: n, height: n, pixelFormat: PixelFormat.rgba8888)
      .instantiateCodec();
  return _grain = (await codec.getNextFrame()).image;
}

Future<void> render(String name, int w, int h, void Function(Canvas) draw, {bool grain = true}) async {
  final tooth = await _grainImage();
  final rec = PictureRecorder();
  final full = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
  final canvas = Canvas(rec, full)..saveLayer(full, Paint());
  draw(canvas);
  if (grain) {
    canvas.drawRect(
      full,
      Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = ImageShader(tooth, TileMode.repeated, TileMode.repeated, Matrix4Identity.storage),
    );
  }
  canvas.restore();
  final image = await rec.endRecording().toImage(w, h);
  final data = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  final f = File('$outDir/$name.png');
  f.parent.createSync(recursive: true);
  f.writeAsBytesSync(data!.buffer.asUint8List());
}

abstract final class Matrix4Identity {
  static final Float64List storage = Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
}
