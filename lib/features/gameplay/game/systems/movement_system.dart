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

  /// Where a hop over low cover would land, or null when there is nothing to
  /// hop over or no room beyond it.
  double? hopTarget({
    required double x,
    required int direction,
    required double halfWidth,
    required double minX,
    required double maxX,
    required double maxHeight,
    required double reach,
  }) {
    for (final o in _obstacles) {
      if (!o.isSolid || o.height > maxHeight) continue;
      final gap = direction > 0
          ? o.left - (x + halfWidth)
          : (x - halfWidth) - o.right;
      if (gap < -1 || gap > reach) continue;
      double beyond(Obstacle b) => direction > 0
          ? b.right + halfWidth + 6
          : b.left - halfWidth - 6;
      // Cover standing too close together to land between is cleared in one go.
      var land = beyond(o);
      Obstacle? next;
      do {
        next = _obstacles
            .where(
              (b) =>
                  b.isSolid &&
                  b.height <= maxHeight &&
                  land + halfWidth > b.left &&
                  land - halfWidth < b.right,
            )
            .firstOrNull;
        if (next != null) land = beyond(next);
      } while (next != null);
      if (land >= minX && land <= maxX) return land;
    }
    return null;
  }

  bool isInsideSolid(double x, double y) {
    for (final o in _obstacles) {
      if (o.isSolid && x > o.left && x < o.right && y > o.top) return true;
    }
    return false;
  }
}
