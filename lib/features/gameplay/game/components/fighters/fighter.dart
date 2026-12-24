import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../../../app/constants/game_constants.dart';
import '../../animation/fighter_anim.dart';
import '../../game_assets.dart';
import '../../snowball_game.dart';
import '../projectiles/snowball.dart';

/// Shared body for Pip and every opponent: health, animation and hitbox.
///
/// [position] is where the feet touch the ground.
abstract class Fighter extends PositionComponent
    with CollisionCallbacks, HasGameReference<SnowballGame> {
  Fighter({
    required this.team,
    required this.spriteId,
    required this.maxHealth,
    required this.bodyScale,
    required this.facing,
    required Vector2 position,
  }) : health = maxHealth,
       super(
         position: position,
         anchor: Anchor.bottomCenter,
         priority: 10,
         size: Vector2(GameConstants.bodyWidth, GameConstants.bodyHeight) *
             bodyScale,
       );

  final Team team;
  final String spriteId;
  final double maxHealth;
  final double bodyScale;

  double health;
  int facing;
  double velocityX = 0;

  FighterAnim _anim = FighterAnim.idle;
  double _animTime = 0;
  bool _oneShot = false;
  FighterAnim _base = FighterAnim.idle;
  double _flash = 0;

  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  static final Paint _shadow = Paint()..color = const Color(0x33354B66);
  late final Image _sheet = game.images.fromCache(GameAssets.fighter(spriteId));

  bool get isDefeated => health <= 0;
  bool get canBeHit => !isDefeated;
  double get healthFraction => (health / maxHealth).clamp(0, 1).toDouble();
  double get halfWidth => width / 2;
  FighterAnim get anim => _anim;

  /// Where thrown snowballs leave the hand.
  double get handX => x + facing * 24 * bodyScale;
  double get handY => y - GameConstants.throwHeight * bodyScale;

  @override
  Future<void> onLoad() async =>
      add(RectangleHitbox()..collisionType = CollisionType.passive);

  /// The looping animation shown whenever no one-shot is playing.
  set baseAnim(FighterAnim value) {
    if (_base == value) return;
    _base = value;
    if (!_oneShot) _start(value, oneShot: false);
  }

  void playOnce(FighterAnim value) => _start(value, oneShot: true);

  void _start(FighterAnim value, {required bool oneShot}) {
    _anim = value;
    _animTime = 0;
    _oneShot = oneShot;
  }

  void turnTo(int direction) {
    if (direction == 0 || direction == facing) return;
    facing = direction;
    if (!_oneShot) playOnce(FighterAnim.turn);
  }

  void flash() => _flash = 0.18;

  void advanceAnimation(double dt) {
    _flash = math.max(0, _flash - dt);
    _animTime += dt;
    // Defeat holds its last frame; other one-shots fall back to the base loop.
    if (_oneShot && !isDefeated && _animTime >= _anim.duration) {
      _start(_base, oneShot: false);
    }
  }

  int get _frame {
    final raw = (_animTime * _anim.fps).floor();
    final local = _anim.loop
        ? raw % _anim.frames
        : math.min(raw, _anim.frames - 1);
    return _anim.start + local;
  }

  @override
  void render(Canvas canvas) {
    final feetX = width / 2;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(feetX, height + 2),
        width: width * 1.15,
        height: 18 * bodyScale,
      ),
      _shadow,
    );
    const c = FighterSheet.cell;
    final f = _frame;
    final s = FighterSheet.worldScale * bodyScale;
    canvas
      ..save()
      ..translate(feetX, height)
      ..scale(facing * s, s);
    if (_flash > 0) canvas.scale(1 + _flash * 0.5, 1 - _flash * 0.5);
    canvas.drawImageRect(
      _sheet,
      Rect.fromLTWH(
        (f % FighterSheet.columns) * c,
        (f ~/ FighterSheet.columns) * c,
        c,
        c,
      ),
      const Rect.fromLTWH(-FighterSheet.pivotX, -FighterSheet.pivotY, c, c),
      _paint,
    );
    canvas.restore();
    renderOverlay(canvas);
  }

  /// Status effects drawn over the body.
  void renderOverlay(Canvas canvas) {}

  void drawOver(Canvas canvas, String asset, double inflate) {
    final image = game.images.fromCache(asset);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      size.toRect().inflate(inflate),
      _paint,
    );
  }
}
