import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/game_audio.dart';
import '../providers.dart';
import '../theme/palette.dart';
import 'game_icon.dart';
import 'sketch_box.dart';

/// The one button used everywhere: bounces, clicks and reads aloud.
class SketchButton extends ConsumerStatefulWidget {
  const SketchButton({
    super.key,
    this.label,
    this.icon,
    this.onPressed,
    this.color = Palette.sunshine,
    this.iconSize = 26,
    this.fontSize = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    this.radius = 22,
    this.vertical = false,
    this.badge = false,
    this.semanticLabel,
    this.flipIcon = false,
  }) : assert(label != null || semanticLabel != null, 'Icon buttons need a label');

  final String? label;
  final String? icon;
  final VoidCallback? onPressed;
  final Color color;
  final double iconSize;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool vertical;

  /// Shows a small dot: something is waiting here.
  final bool badge;
  final String? semanticLabel;
  final bool flipIcon;

  @override
  ConsumerState<SketchButton> createState() => _SketchButtonState();
}

class _SketchButtonState extends ConsumerState<SketchButton> {
  bool _down = false;

  void _press(bool value) {
    if (widget.onPressed != null) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final content = [
      if (widget.icon != null)
        Opacity(
          opacity: enabled ? 1 : 0.5,
          child: GameIcon(widget.icon!, size: widget.iconSize, flip: widget.flipIcon),
        ),
      if (widget.icon != null && widget.label != null)
        const SizedBox(width: 8, height: 2),
      if (widget.label != null)
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SketchText(
              widget.label!,
              maxLines: 1,
              style: AppText.button.copyWith(
                fontSize: widget.fontSize,
                color: enabled ? Palette.ink : Palette.inkSoft,
              ),
            ),
          ),
        ),
    ];
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapCancel: () => _press(false),
        onTapUp: (_) => _press(false),
        onTap: enabled
            ? () {
                ref.read(audioProvider).play(Sfx.click);
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutBack,
          child: Stack(
            // Lets a stretched button really fill its slot.
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: SketchBox(
                  color: enabled ? widget.color : Palette.disabled,
                  radius: widget.radius,
                  padding: widget.padding,
                  seed: (widget.label ?? widget.icon ?? '').length + 3,
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: widget.vertical
                        ? Column(mainAxisSize: MainAxisSize.min, children: content)
                        : Row(mainAxisSize: MainAxisSize.min, children: content),
                  ),
                ),
              ),
              if (widget.badge)
                const Positioned(
                  right: -3,
                  top: -5,
                  child: GameIcon('ui/star', size: 22),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
