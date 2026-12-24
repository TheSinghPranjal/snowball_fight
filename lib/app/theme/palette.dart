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

ThemeData buildTheme() => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: Palette.sky,
    surface: Palette.snow,
    onSurface: Palette.ink,
  ),
  scaffoldBackgroundColor: Palette.icyBlue,
  fontFamily: 'PatrickHand',
  textTheme: const TextTheme(bodyMedium: AppText.body),
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
    },
  ),
);
