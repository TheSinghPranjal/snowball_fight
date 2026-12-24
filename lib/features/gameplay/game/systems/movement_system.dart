import '../components/environment/obstacle.dart';

/// Keeps fighters inside the battlefield and out of solid scenery.
class MovementSystem {
  MovementSystem(this._obstacles);

  final List<Obstacle> _obstacles;

  /// The furthest a body may travel from [fromX] towards [toX].
  ///
  /// [elevation] is the height of the feet: scenery below them never blocks.
  double resolve({
    required double fromX,
    required double toX,
    required double halfWidth,
    required double minX,
    required double maxX,
    double elevation = 0,
  }) {
    var x = toX;
    for (final o in _obstacles) {
      if (!o.isSolid || o.height <= elevation + 1) continue;
      if (fromX <= o.x && x + halfWidth > o.left && fromX < x) {
        x = o.left - halfWidth;
      } else if (fromX > o.x && x - halfWidth < o.right && fromX > x) {
        x = o.right + halfWidth;
      }
    }
    // Never push someone backwards past where they already stood.
    if (toX >= fromX && x < fromX) x = fromX;
    if (toX <= fromX && x > fromX) x = fromX;
    return x.clamp(minX, maxX).toDouble();
  }

  bool isInsideSolid(double x, double y) {
    for (final o in _obstacles) {
      if (o.isSolid && x > o.left && x < o.right && y > o.top) return true;
    }
    return false;
  }
}
