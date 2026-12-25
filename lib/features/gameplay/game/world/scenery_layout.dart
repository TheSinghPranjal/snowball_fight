/// Layer geometry shared by the art generator and the game.
abstract final class SceneryLayout {
  static const double layerWidth = 2400;
  static const double layerLeft = -320;

  static const double farTop = 110;
  static const double farHeight = 360;
  static const double midTop = 170;
  static const double midHeight = 380;
  static const double groundTop = 510;
  static const double groundHeight = 260;

  /// Horizon of the bay's lagoon, and the near bank on tall screens.
  static const double lagoonTop = 443;
  static const double shoreTop = 738;

  /// Rocks along the lagoon, in middle-layer coordinates.
  static const lagoonRocks = [505.0, 785.0, 1110.0, 1285.0, 1610.0, 1815.0, 2165.0];

  /// Cottages on the village middle layer: left edge, width, wall height.
  static const cottages = [
    (180.0, 190.0, 120.0),
    (560.0, 230.0, 135.0),
    (1010.0, 180.0, 115.0),
    (1420.0, 240.0, 140.0),
    (1900.0, 200.0, 125.0),
  ];
  static const igloos = [
    (260.0, 220.0),
    (800.0, 180.0),
    (1330.0, 240.0),
    (1880.0, 200.0),
  ];

  /// Lit windows, in layer coordinates.
  static final Map<String, List<(double, double)>> windows = {
    'village': [
      for (final (x, w, h) in cottages) ...[
        (x + w * 0.24, midHeight - h * 0.55),
        (x + w * 0.76, midHeight - h * 0.55),
      ],
    ],
    'bay': const [(640, midHeight - 237)],
    'castle': const [
      (820, 232),
      (1060, 205),
      (1200, 196),
      (1340, 205),
      (1580, 232),
    ],
  };
}
