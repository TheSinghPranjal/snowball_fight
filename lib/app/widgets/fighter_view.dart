import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/gameplay/game/animation/fighter_anim.dart';
import '../../features/gameplay/game/game_assets.dart';

/// Plays battle sprite sheets inside ordinary screens.
class FighterView extends StatefulWidget {
  const FighterView({
    super.key,
    required this.id,
    this.anims = const [FighterAnim.idle],
    this.size = 160,
    this.flip = false,
  });

  final String id;

  /// Played one after another, then from the start again.
  final List<FighterAnim> anims;
  final double size;
  final bool flip;

  @override
  State<FighterView> createState() => _FighterViewState();
}

class _FighterViewState extends State<FighterView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<int> _frame = ValueNotifier(0);
  ImageStream? _stream;
  ui.Image? _sheet;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    setState(() {
      _sheet?.dispose();
      _sheet = info.image.clone();
    });
    info.dispose();
  });

  @override
  void initState() {
    super.initState();
    unawaited(_ticker.start());
  }

  void _tick(Duration elapsed) {
    var t = elapsed.inMilliseconds / 1000;
    final total = widget.anims.fold(0.0, (s, a) => s + a.duration);
    t %= total;
    for (final a in widget.anims) {
      if (t < a.duration) {
        _frame.value = a.start + (t * a.fps).floor().clamp(0, a.frames - 1);
        return;
      }
      t -= a.duration;
    }
  }

  void _load() {
    final next = AssetImage('assets/images/${GameAssets.fighter(widget.id)}')
        .resolve(createLocalImageConfiguration(context));
    if (next.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = next..addListener(_listener);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(FighterView old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _load();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _stream?.removeListener(_listener);
    _sheet?.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Transform.flip(
    flipX: widget.flip,
    child: CustomPaint(
      size: Size.square(widget.size),
      painter: _sheet == null ? null : _FramePainter(_sheet!, _frame),
    ),
  );
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.sheet, this.frame) : super(repaint: frame);

  final ui.Image sheet;
  final ValueNotifier<int> frame;

  @override
  void paint(Canvas canvas, Size size) {
    const c = FighterSheet.cell;
    canvas.drawImageRect(
      sheet,
      Rect.fromLTWH(
        (frame.value % FighterSheet.columns) * c,
        (frame.value ~/ FighterSheet.columns) * c,
        c,
        c,
      ),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.sheet != sheet;
}
