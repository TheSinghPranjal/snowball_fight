import 'dart:math' as math;

import 'package:flame/components.dart';

import '../../../../app/constants/game_constants.dart';
import '../snowball_game.dart';

/// Fits the battlefield to any screen and scrolls it smoothly.
class CameraRig extends Component {
  CameraRig(this.game);

  /// Passed in, because the first resize arrives before anything is mounted.
  final SnowballGame game;

  /// Lowest world height on screen. Tall screens split their extra height
  /// between sky above and shore below, so controls never cover the fight.
  double bottom = GameConstants.virtualHeight;

  double _x = 0;
  bool _snapped = false;

  void fit() {
    final view = game.canvasSize;
    if (view.x <= 0 || view.y <= 0) return;
    // Wide phones show 720 units of height. Squarer tablets zoom out until
    // enough of the battlefield fits, and gain extra sky instead.
    game.camera.viewfinder
      ..anchor = Anchor.bottomLeft
      ..zoom = math.min(
        view.y / GameConstants.virtualHeight,
        view.x /
            (view.x < view.y
                ? GameConstants.minUprightWidth
                : GameConstants.minVisibleWidth),
      );
    final extra =
        view.y / game.camera.viewfinder.zoom - GameConstants.virtualHeight;
    bottom = GameConstants.virtualHeight + math.min(extra * 0.4, 440);
    _snapped = false;
  }

  @override
  void update(double dt) {
    final battle = game.battle;
    if (!battle.isLoaded) return;
    final visible = game.canvasSize.x / game.camera.viewfinder.zoom;
    final worldWidth = game.setup.level.worldWidth;

    final double target;
    if (visible >= worldWidth) {
      target = (worldWidth - visible) / 2;
    } else {
      // Follow the aim while aiming; otherwise frame player and opponents.
      final double focus;
      if (battle.player.aiming) {
        focus = battle.aimGuide.landingX - visible * 0.15;
      } else {
        final foes = battle.activeEnemies;
        final nearest = foes.isEmpty
            ? battle.player.x
            : foes.map((e) => e.x).reduce(math.min);
        focus = (battle.player.x + nearest) / 2 + 60;
      }
      // The player always stays on screen.
      final playerLimit = battle.player.x - (battle.player.aiming ? 50 : 90);
      target = math
          .min(focus - visible / 2, playerLimit)
          .clamp(0, worldWidth - visible)
          .toDouble();
    }
    _x = _snapped ? _x + (target - _x) * (1 - math.exp(-3.5 * dt)) : target;
    _snapped = true;
    game.camera.viewfinder.position = Vector2(_x, bottom);
  }
}
