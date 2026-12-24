import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

/// Tells text whether it sits on a dark panel.
class _Surface extends InheritedWidget {
  const _Surface({required this.dark, required super.child});

  final bool dark;

  static bool isDark(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Surface>()?.dark ?? false;

  @override
  bool updateShouldNotify(_Surface old) => old.dark != dark;
}

/// [Text] whose ink turns pale on dark panels. Identical to [Text] in Light
/// Mode and on brightly coloured buttons.
class SketchText extends StatelessWidget {
  const SketchText(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow});

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// [style] adjusted for the panel around [context].
  static TextStyle? adapt(BuildContext context, TextStyle? style) {
    if (!_Surface.isDark(context)) return style;
    return switch (style?.color) {
      Palette.ink => style!.copyWith(color: NightPalette.text),
      Palette.inkSoft => style!.copyWith(color: NightPalette.textSoft),
      _ => style,
    };
  }

  @override
  Widget build(BuildContext context) => Text(
    data,
    style: adapt(context, style),
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}

/// A rounded panel that looks drawn with pencil and filled with crayon.
class SketchBox extends StatelessWidget {
  const SketchBox({
    super.key,
    this.child,
    this.color = Palette.snow,
    this.radius = 20,
    this.padding = const EdgeInsets.all(12),
    this.border = 3,
    this.shadow = true,
    this.seed = 1,
    this.fill = 1,
  });

  final Widget? child;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double border;
  final bool shadow;
  final int seed;

  /// Share of the width that is coloured in; used by progress bars.
  final double fill;

  @override
  Widget build(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    final surface = !night
        ? color
        : switch (color) {
            Palette.snow => NightPalette.surface,
            Palette.disabled => NightPalette.disabled,
            _ => color,
          };
    final darkSurface = surface != color;
    return CustomPaint(
      painter: _SketchPainter(
        surface,
        radius,
        border,
        shadow,
        seed,
        fill,
        outline: !night
            ? Palette.ink
            : darkSurface
            ? NightPalette.outline
            : NightPalette.outlineOnBright,
        track: night ? NightPalette.track : Palette.snow,
      ),
      child: _Surface(
        dark: darkSurface,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  _SketchPainter(this.color, this.radius, this.border, this.shadow, this.seed, this.fill, {required this.outline, required this.track});

  final Color color;
  final double radius;
  final double border;
  final bool shadow;
  final int seed;
  final double fill;
  final Color outline;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.min(radius, size.shortestSide / 2)),
    );
    if (shadow) {
      canvas.drawRRect(
        shape.shift(const Offset(2, 4)),
        Paint()..color = Palette.ink.withValues(alpha: 0.22),
      );
    }
    canvas.save();
    canvas.clipRRect(shape);
    if (fill < 1) canvas.drawRect(rect, Paint()..color = track);
    final inner = Rect.fromLTWH(0, 0, size.width * fill, size.height);
    canvas
      ..clipRect(inner)
      ..drawRect(inner, Paint()..color = color);
    // Crayon hatching, darker towards the bottom edge.
    final light = Color.lerp(color, Colors.white, 0.6)!;
    final dark = Color.lerp(color, Palette.ink, 0.28)!;
    final stroke = Paint()..strokeCap = StrokeCap.round;
    for (var x = -size.height; x < inner.width; x += 7) {
      stroke
        ..color = (r.nextBool() ? light : dark).withValues(
          alpha: 0.06 + r.nextDouble() * 0.12,
        )
        ..strokeWidth = 2 + r.nextDouble() * 2.5;
      canvas.drawLine(
        Offset(x + size.height, r.nextDouble() * 6),
        Offset(x, size.height - r.nextDouble() * 6),
        stroke,
      );
    }
    canvas
      ..drawRect(
        Rect.fromLTRB(0, size.height - 5, size.width, size.height),
        Paint()..color = dark.withValues(alpha: 0.25),
      )
      ..restore();
    if (border <= 0) return;
    // Two slightly different pencil passes.
    final pencil = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    for (var pass = 0; pass < 2; pass++) {
      final path = Path();
      final base = Path()..addRRect(shape.deflate(border / 2));
      for (final m in base.computeMetrics()) {
        final n = math.max(28, (m.length / 7).round());
        final points = <Offset>[];
        for (var i = 0; i < n; i++) {
          final t = m.getTangentForOffset(m.length * i / n)!;
          final wobble = (r.nextDouble() - 0.5) * (pass == 0 ? 0.8 : 1.8);
          points.add(t.position + Offset(-t.vector.dy, t.vector.dx) * wobble);
        }
        // Curves through the midpoints keep small corners round.
        final start = (points.last + points.first) / 2;
        path.moveTo(start.dx, start.dy);
        for (var i = 0; i < n; i++) {
          final p = points[i], mid = (p + points[(i + 1) % n]) / 2;
          path.quadraticBezierTo(p.dx, p.dy, mid.dx, mid.dy);
        }
      }
      canvas.drawPath(
        path..close(),
        pencil
          ..strokeWidth = pass == 0 ? border : border * 0.4
          ..color = outline.withValues(alpha: pass == 0 ? 1 : 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(_SketchPainter old) =>
      old.color != color ||
      old.outline != outline ||
      old.track != track ||
      old.fill != fill ||
      old.radius != radius ||
      old.border != border ||
      old.seed != seed;
}

/// Rounded progress or health bar with a readable label.
class SketchBar extends StatelessWidget {
  const SketchBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 20,
    this.label,
  });

  final double value;
  final Color color;
  final double height;
  final String? label;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: SketchBox(
            color: color,
            fill: value.clamp(0, 1).toDouble(),
            radius: height / 2,
            border: 2.4,
            shadow: false,
            padding: EdgeInsets.zero,
          ),
        ),
        if (label != null)
          Text(
            label!,
            style: AppText.small.copyWith(color: Palette.ink, fontSize: height * 0.72),
          ),
      ],
    ),
  );
}
