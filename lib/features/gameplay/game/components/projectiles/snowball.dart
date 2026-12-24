import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../../../app/constants/game_constants.dart';
import '../../../domain/systems/ballistics.dart';
import '../../game_assets.dart';
import '../../snowball_game.dart';
import '../environment/obstacle.dart';
import '../fighters/fighter.dart';
import 'snowball_kind.dart';

enum Team { player, enemy }

/// A real moving snowball. Instances are pooled and stay mounted for the whole
/// battle; [live] switches physics, collisions and drawing on and off.
class Snowball extends PositionComponent
    with CollisionCallbacks, HasGameReference<SnowballGame> {
  Snowball() : super(anchor: Anchor.center, priority: 30);

  static int _nextId = 0;

  final CircleHitbox _hitbox = CircleHitbox()
    ..collisionType = CollisionType.inactive;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  bool live = false;

  /// Changes on every launch, so AI can tell reused instances apart.
  int id = 0;
  int throwId = 0;
  Team team = Team.player;
  SnowballKind kind = SnowballKind.normal;
  double damage = 0;
  Vec origin = (x: 0, y: 0);
  Vec velocity = (x: 0, y: 0);

  /// Where and when the ball reaches the ground.
  double landingX = 0;
  double landingTime = 0;
  double _time = 0;
  double _sinceTrail = 0;

  double get timeToLanding => landingTime - _time;

  /// World position [seconds] from now, on the exact flight path.
  Vec predict(double seconds) =>
      Ballistics.positionAt(origin, velocity, _time + seconds * kind.speed);

  @override
  Future<void> onLoad() async => add(_hitbox);

  void launch({
    required Vec from,
    required Vec launchVelocity,
    required SnowballKind ballKind,
    required Team owner,
    required double baseDamage,
    required int throwNumber,
  }) {
    id = ++_nextId;
    throwId = throwNumber;
    origin = from;
    velocity = launchVelocity;
    kind = ballKind;
    team = owner;
    damage = baseDamage * ballKind.damage;
    _time = 0;
    _sinceTrail = 0;
    landingTime =
        Ballistics.timeToHeight(from, launchVelocity, GameConstants.groundY) ??
        GameConstants.maxProjectileLifetime;
    landingX = Ballistics.positionAt(from, launchVelocity, landingTime).x;
    size = Vector2.all(ballKind.radius * 2);
    position.setValues(from.x, from.y);
    _hitbox
      ..radius = ballKind.radius
      ..position.setZero()
      ..collisionType = CollisionType.active;
    live = true;
  }

  void retire() {
    live = false;
    _hitbox.collisionType = CollisionType.inactive;
  }

  @override
  void update(double dt) {
    if (!live) return;
    _time += dt * kind.speed;
    final p = Ballistics.positionAt(origin, velocity, _time);
    position.setValues(p.x, p.y);
    angle += dt * 7 * velocity.x.sign;

    _sinceTrail += dt;
    if (_sinceTrail > 0.045) {
      _sinceTrail = 0;
      game.battle.particles.trail(p.x, p.y, kind);
    }
    if (p.y >= GameConstants.groundY) {
      position.y = GameConstants.groundY;
      game.battle.combat.onGroundHit(this);
    } else if (_time > GameConstants.maxProjectileLifetime ||
        (p.x - origin.x).abs() > GameConstants.maxProjectileDistance) {
      retire();
    }
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    // `live` turns false on the first contact, so one ball hits only once.
    if (!live) return;
    if (other is Fighter && other.team != team && other.canBeHit) {
      game.battle.combat.onFighterHit(this, other);
    } else if (other is Obstacle) {
      game.battle.combat.onObstacleHit(this, other);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!live) return;
    final image = game.images.fromCache(GameAssets.ball(kind.name));
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      size.toRect().inflate(kind.radius * 0.15),
      _paint,
    );
  }
}
