import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/gameplay/game/game_assets.dart';
import '../theme/palette.dart';

/// The battle scenery reused behind menus, with drifting clouds, birds and
/// falling snow.
class StoryBackground extends StatefulWidget {
  const StoryBackground({super.key, this.region = 'village', this.child});

  final String region;
  final Widget? child;

  @override
  State<StoryBackground> createState() => _StoryBackgroundState();
}

class _StoryBackgroundState extends State<StoryBackground>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (e) => _time.value = e.inMicroseconds / 1e6,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final h = box.maxHeight, w = box.maxWidth;
      final k = math.max(h / 720, w / 1900);
      Widget layer(String asset, double top, double height, double shift) =>
          Positioned(
            // Anchored to the bottom, so tall tablets simply see more sky.
            bottom: (720 - top - height) * k,
            left: (w - 2400 * k) / 2 + shift * k,
            width: 2400 * k,
            height: height * k,
            child: _image(asset, BoxFit.fill),
          );
      return Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _image(GameAssets.sky(widget.region), BoxFit.cover),
                layer(GameAssets.far(widget.region), 130, 360, 0),
                if (widget.region == 'bay')
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 170 * k,
                    height: 88 * k,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFA6E6E4), Color(0xFF55B4CF)],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var i = 0; i < 3; i++)
            ValueListenableBuilder(
              valueListenable: _time,
              child: _image(GameAssets.cloud, BoxFit.contain),
              builder: (context, t, child) {
                final cw = w * (0.15 + 0.04 * i);
                final x = (i * w * 0.45 + t * (6 + 4 * i)) % (w + cw * 2) - cw;
                return Positioned(
                  left: x,
                  top: h * (0.05 + 0.09 * (i * 2 % 3)),
                  width: cw,
                  child: child!,
                );
              },
            ),
          RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                layer(GameAssets.mid(widget.region), 170, 380, -40),
                layer(GameAssets.ground(widget.region), 510, 260, 0),
              ],
            ),
          ),
          if (Theme.of(context).brightness == Brightness.dark)
            const ColoredBox(color: NightPalette.veil),
          IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(painter: _SkyLife(_time))),
          ),
          ?widget.child,
        ],
      );
    },
  );

  Widget _image(String asset, BoxFit fit) => Image.asset(
    'assets/images/$asset',
    fit: fit,
    alignment: fit == BoxFit.cover ? const Alignment(0.76, 0) : Alignment.center,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}

class _SkyLife extends CustomPainter {
  _SkyLife(this.time) : super(repaint: time);

  final ValueNotifier<double> time;
  static final List<double> _seeds = List.generate(
    45 * 3,
    (i) => math.Random(i * 77).nextDouble(),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final flake = Paint()..color = const Color(0xCCFFFDF5);
    for (var i = 0; i < _seeds.length; i += 3) {
      final depth = 0.4 + _seeds[i + 2] * 0.6;
      final y = (_seeds[i + 1] + t * 0.06 * depth) % 1 * (size.height + 20) - 10;
      final x = (_seeds[i] * size.width + math.sin(t * depth + i) * 18) % size.width;
      canvas.drawCircle(Offset(x, y), 1.3 + depth * 2.4, flake);
    }
    final ink = Paint()
      ..color = const Color(0xAA354B66)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final x = (t * 34 + i * 40) % (size.width * 1.6) - 50;
      final y = size.height * 0.24 + math.sin(t * 1.3 + i) * 9 + i * 11;
      final flap = math.sin(t * 9 + i * 1.7) * 5;
      canvas
        ..drawArc(Rect.fromLTWH(x - 12, y - flap, 12, 9), math.pi * 1.1, math.pi * .8, false, ink)
        ..drawArc(Rect.fromLTWH(x, y - flap, 12, 9), math.pi * 1.1, math.pi * .8, false, ink);
    }
  }

  @override
  bool shouldRepaint(_SkyLife old) => false;
}
