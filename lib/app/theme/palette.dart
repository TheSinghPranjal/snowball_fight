import 'package:material_ui/material_ui.dart';

/// Design tokens: the cheerful winter palette.
abstract final class Palette {
  static const icyBlue = Color(0xFFB9E7FA);
  static const sky = Color(0xFF70C9F2);
  static const snow = Color(0xFFFFFDF5);
  static const mint = Color(0xFFA8E6CF);
  static const lavender = Color(0xFFD8CCF5);
  static const coral = Color(0xFFFF9F91);
  static const sunshine = Color(0xFFFFE28A);
  static const ink = Color(0xFF354B66);

  /// Quiet text; still 4.5:1 on snow.
  static const inkSoft = Color(0xFF5A6E87);
  static const disabled = Color(0xFFD3DEE8);
}

/// Dark Mode counterparts. Only neutral surfaces change; the crayon colours
/// stay bright, so buttons look and read the same in both modes.
abstract final class NightPalette {
  static const surface = Color(0xFF2A3C55);
  static const disabled = Color(0xFF465872);
  static const text = Color(0xFFF3F6FB);
  static const textSoft = Color(0xFFC3D0E0);

  /// Pencil line around dark surfaces, and around bright ones.
  static const outline = Color(0xFF9DB2CC);
  static const outlineOnBright = Color(0xFF1B2838);

  /// Uncoloured part of progress bars; dark labels stay readable on it.
  static const track = Color(0xFFC9D5E3);

  /// Laid over the painted scenery behind menus.
  static const veil = Color(0xB3101B2E);
  static const backdrop = Color(0xFF16233A);
}

abstract final class AppText {
  static const title = TextStyle(
    fontFamily: 'Sniglet',
    fontWeight: FontWeight.w800,
    fontSize: 26,
    color: Palette.ink,
    height: 1.1,
  );
  static const button = TextStyle(
    fontFamily: 'Sniglet',
    fontWeight: FontWeight.w800,
    fontSize: 18,
    color: Palette.ink,
    height: 1.1,
  );
  static const body = TextStyle(
    fontFamily: 'PatrickHand',
    fontSize: 18,
    color: Palette.ink,
    height: 1.15,
  );
  static const small = TextStyle(
    fontFamily: 'PatrickHand',
    fontSize: 16,
    color: Palette.inkSoft,
    height: 1.1,
  );
}

ThemeData buildTheme([Brightness brightness = Brightness.light]) {
  final dark = brightness == Brightness.dark;
  final text = dark ? NightPalette.text : Palette.ink;
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.sky,
      brightness: brightness,
      surface: dark ? NightPalette.surface : Palette.snow,
      onSurface: text,
    ),
    scaffoldBackgroundColor: dark ? NightPalette.backdrop : Palette.icyBlue,
    fontFamily: 'PatrickHand',
    textTheme: TextTheme(bodyMedium: AppText.body.copyWith(color: text)),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
