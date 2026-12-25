import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/palette.dart';
import '../../../../app/widgets/game_icon.dart';
import '../../../../app/widgets/sketch_box.dart';
import '../../domain/entities/special_attack.dart';

/// Acts on touch-down for as long as it is held. Uses raw pointers, so moving
/// with one thumb never blocks aiming with the other.
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.size,
    required this.label,
    required this.onChanged,
    this.icon,
    this.text,
    this.flip = false,
    this.highlight = false,
  });

  final double size;
  final String label;
  final String? icon;
  final String? text;
  final bool flip;
  final bool highlight;
  final ValueChanged<bool> onChanged;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> {
  bool _down = false;

  void _set(bool value) {
    if (_down == value) return;
    setState(() => _down = value);
    widget.onChanged(value);
  }

  @override
  void dispose() {
    // The HUD can vanish mid-press; never leave the hero walking.
    if (_down) widget.onChanged(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    excludeSemantics: true,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: _Face(
        size: widget.size,
        icon: widget.icon,
        text: widget.text,
        flip: widget.flip,
        color: _down ? Palette.sunshine : Palette.sky,
        pressed: _down,
        highlight: widget.highlight,
      ),
    ),
  );
}

/// Tap button with an optional cooldown shade and item count.
class CooldownButton extends StatefulWidget {
  const CooldownButton({
    super.key,
    required this.size,
    required this.label,
    required this.color,
    required this.onPressed,
    this.icon,
    this.text,
    this.flip = false,
    this.cooldown = 0,
    this.count,
    this.highlight = false,
  });

  final double size;
  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final String? icon;
  final String? text;
  final bool flip;

  /// 1 has just been used, 0 is ready.
  final double cooldown;
  final int? count;
  final bool highlight;

  @override
  State<CooldownButton> createState() => _CooldownButtonState();
}

class _CooldownButtonState extends State<CooldownButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && widget.cooldown == 0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        // Battle actions fire on touch-down, which feels instant.
        onPointerDown: (_) {
          setState(() => _down = true);
          if (enabled) widget.onPressed!();
        },
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: _Face(
          size: widget.size,
          icon: widget.icon,
          text: widget.text,
          flip: widget.flip,
          color: enabled ? widget.color : Palette.disabled,
          pressed: _down,
          shade: widget.cooldown,
          count: widget.count,
          highlight: widget.highlight,
        ),
      ),
    );
  }
}

/// One level of the magic meter. Fills with mana, glows when it can be cast.
class SpecialButton extends StatelessWidget {
  const SpecialButton({
    super.key,
    required this.type,
    required this.size,
    required this.charge,
    required this.unlocked,
    required this.ready,
    required this.onPressed,
  });

  final SpecialAttackType type;
  final double size;
  final double charge;
  final bool unlocked;
  final bool ready;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: ready,
    label: '${type.label}, ${!unlocked
        ? 'locked'
        : ready
        ? 'ready'
        : 'magic ${(charge * 100).round()} percent'}',
    excludeSemantics: true,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: ready ? (_) => onPressed() : null,
      child: _Face(
        size: size,
        icon: unlocked ? 'ui/${type.name}' : 'ui/lock',
        iconScale: unlocked ? 0.8 : 0.5,
        color: ready ? Palette.sunshine : Palette.lavender,
        dim: !ready,
        fill: charge,
        highlight: ready,
      ),
    ),
  );
}

class _Face extends StatelessWidget {
  const _Face({
    required this.size,
    required this.color,
    this.icon,
    this.text,
    this.flip = false,
    this.pressed = false,
    this.shade = 0,
    this.count,
    this.highlight = false,
    this.dim = false,
    this.fill = 1,
    this.iconScale = 0.66,
  });

  final double size;
  final Color color;
  final String? icon;
  final String? text;
  final bool flip;
  final bool pressed;
  final double shade;
  final int? count;
  final bool highlight;
  final bool dim;
  final double fill;
  final double iconScale;

  @override
  Widget build(BuildContext context) => _Glow(
    on: highlight,
    child: AnimatedScale(
      scale: pressed ? 0.9 : 1,
      duration: const Duration(milliseconds: 90),
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: SketchBox(color: color, fill: fill, radius: size * 0.34, padding: EdgeInsets.zero),
            ),
            Opacity(
              opacity: dim ? 0.55 : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) GameIcon(icon!, size: size * (text == null ? iconScale : 0.48), flip: flip),
                  if (text != null) SketchText(text!, style: AppText.button.copyWith(fontSize: size * (text!.length == 1 ? 0.62 : icon == null ? 0.3 : 0.2))),
                ],
              ),
            ),
            if (shade > 0)
              Positioned.fill(child: CustomPaint(painter: _CooldownPainter(shade))),
            if (count != null)
              Positioned(
                right: -4,
                bottom: -4,
                child: SketchBox(
                  padding: EdgeInsets.symmetric(horizontal: size * 0.12),
                  border: 1.6,
                  shadow: false,
                  child: SketchText('$count', style: AppText.small.copyWith(color: Palette.ink, fontSize: size * 0.3)),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _CooldownPainter extends CustomPainter {
  _CooldownPainter(this.left);

  final double left;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawArc(
    (Offset.zero & size).deflate(size.width * 0.12),
    -math.pi / 2,
    -math.pi * 2 * left,
    true,
    Paint()..color = Palette.ink.withValues(alpha: 0.45),
  );

  @override
  bool shouldRepaint(_CooldownPainter old) => old.left != left;
}

/// Gentle attention pulse for tutorial hints and ready magic.
class _Glow extends StatefulWidget {
  const _Glow({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<_Glow> createState() => _GlowState();
}

class _GlowState extends State<_Glow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  void _sync() {
    if (widget.on && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.on && _c.value != 0) {
      _c.animateTo(0, duration: const Duration(milliseconds: 150));
    }
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_Glow old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) => Transform.scale(
      scale: 1 + _c.value * 0.08,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            if (_c.value > 0)
              BoxShadow(color: Palette.sunshine.withValues(alpha: 0.9 * _c.value), blurRadius: 18, spreadRadius: 5),
          ],
        ),
        child: child,
      ),
    ),
  );
}
