/// Every animation in a fighter sprite sheet, in sheet order.
///
/// The art generator and the game both read this table, so frame indices can
/// never drift apart. Left-facing variants are the same frames mirrored.
enum FighterAnim {
  idle(6, 5, loop: true),
  walk(6, 11, loop: true),
  turn(2, 14),
  prepare(3, 8),
  aim(2, 3, loop: true),
  throwing(4, 16),
  recoil(2, 9),
  dodgeForward(3, 10),
  dodgeBack(3, 10),
  hit(3, 8),
  slip(5, 7),
  celebrate(6, 8, loop: true),
  defeat(5, 5),
  special(4, 7),
  wave(4, 5, loop: true),
  confused(2, 3, loop: true);

  const FighterAnim(this.frames, this.fps, {this.loop = false});

  final int frames;
  final double fps;
  final bool loop;

  double get duration => frames / fps;

  /// Index of this animation's first frame in the sheet.
  int get start {
    var s = 0;
    for (final a in values) {
      if (a == this) return s;
      s += a.frames;
    }
    return s;
  }
}

abstract final class FighterSheet {
  static const double cell = 224;
  static const int columns = 8;
  static const int rows = 8;

  /// Where the feet touch the ground inside a cell.
  static const double pivotX = 112;
  static const double pivotY = 206;

  /// Sheet pixels to world units.
  static const double worldScale = 0.75;
}
