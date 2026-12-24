import 'package:material_ui/material_ui.dart';

/// Illustrated icon from `assets/images/`, e.g. `ui/coin`.
class GameIcon extends StatelessWidget {
  const GameIcon(this.name, {super.key, this.size = 28, this.flip = false});

  final String name;
  final double size;
  final bool flip;

  @override
  Widget build(BuildContext context) => Transform.flip(
    flipX: flip,
    child: Image.asset(
      'assets/images/$name.webp',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    ),
  );
}
