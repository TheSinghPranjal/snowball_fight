import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextStyle;

/// Short comic words ("Poof!") that double as visual cues for sounds.
class FloatingText extends TextComponent {
  FloatingText(String text, double x, double y, {Color color = const Color(0xFFFFFDF5)})
    : super(
        text: text,
        position: Vector2(x, y),
        anchor: Anchor.center,
        priority: 45,
        textRenderer: TextPaint(
          style: TextStyle(
            fontFamily: 'Sniglet',
            fontSize: 30,
            color: color,
            shadows: const [
              Shadow(color: Color(0xFF354B66), offset: Offset(1.5, 1.5)),
              Shadow(color: Color(0xFF354B66), offset: Offset(-1.5, 1.5)),
              Shadow(color: Color(0xFF354B66), offset: Offset(1.5, -1.5)),
              Shadow(color: Color(0xFF354B66), offset: Offset(-1.5, -1.5)),
            ],
          ),
        ),
      );

  double _time = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    y -= 55 * dt;
    scale.setAll(_time < 0.12 ? 0.6 + _time * 4 : 1.08 - _time * 0.15);
    if (_time > 0.85) removeFromParent();
  }
}
