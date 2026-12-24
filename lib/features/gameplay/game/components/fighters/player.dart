import 'dart:math' as math;
import 'dart:ui';

import '../../../../../app/constants/game_constants.dart';
import '../../../../../core/audio/game_audio.dart';
import '../../../domain/systems/ballistics.dart';
import '../../animation/fighter_anim.dart';
import '../../game_assets.dart';
import '../projectiles/snowball.dart';
import 'fighter.dart';

/// Pip. Input arrives through the methods below; physics runs in [update].
class Player extends Fighter {
  Player({required String heroId, required super.position})
    : super(
        team: Team.player,
        spriteId: heroId,
        maxHealth: GameConstants.playerMaxHealth,
        bodyScale: 1,
        facing: 1,
      );

  int _moveInput = 0;

  bool aiming = false;
  double aimAngle = 48;
  double aimPower = 760;

  double _reload = 0;
  double _releaseIn = -1;
  double _dodgeTime = 0;
  int _dodgeDirection = 0;
  double dodgeCooldown = 0;
  double _chill = 0;
  double _stumble = 0;
  double _sinceStep = 0;

  // Item buffs, in seconds remaining.
  double shieldTime = 0;
  double shieldFactor = 1;
  double speedTime = 0;
  double speedFactor = 1;
  double chillGuardTime = 0;

  bool get isDodging => _dodgeTime > 0;
  bool get isChilled => _chill > 0;
  bool get canThrow => _reload <= 0 && _releaseIn < 0 && !isDefeated;

  /// True briefly after a dodge, for crediting near misses.
  bool get dodgedRecently =>
      dodgeCooldown > GameConstants.dodgeCooldown - 0.75;

  @override
  bool get canBeHit => super.canBeHit && !isDodging;

  void setMove(int direction) => _moveInput = direction.sign;

  bool dodge(int direction) {
    if (dodgeCooldown > 0 || isDefeated || _stumble > 0) return false;
    aiming = false;
    _releaseIn = -1;
    _dodgeDirection = direction;
    _dodgeTime = GameConstants.dodgeDuration;
    dodgeCooldown = GameConstants.dodgeCooldown;
    playOnce(
      direction == facing ? FighterAnim.dodgeForward : FighterAnim.dodgeBack,
    );
    game.callbacks.audio.play(Sfx.dodge);
    game.battle.particles.puff(x, y, count: 7, power: 0.6);
    return true;
  }

  bool beginAim() {
    if (aiming || !canThrow || isDodging) return false;
    aiming = true;
    facing = 1;
    playOnce(FighterAnim.prepare);
    game.callbacks.audio.play(Sfx.prepare, volume: 0.6);
    return true;
  }

  void cancelAim() => aiming = false;

  /// Relative drag: right is stronger, up is higher.
  void adjustAim(double dx, double dy) {
    if (!aiming) return;
    aimPower = (aimPower + dx * 2.1)
        .clamp(GameConstants.minThrowPower, GameConstants.maxThrowPower)
        .toDouble();
    aimAngle = (aimAngle - dy * 0.24)
        .clamp(GameConstants.minThrowAngle, GameConstants.maxThrowAngle)
        .toDouble();
  }

  Vec get handPosition => (x: handX, y: handY);
  Vec get aimVelocity => Ballistics.velocityFrom(
    angleDegrees: aimAngle,
    power: aimPower,
    facing: facing,
  );

  bool releaseThrow() {
    if (!canThrow || isDodging) return false;
    aiming = false;
    facing = 1;
    playOnce(FighterAnim.throwing);
    _releaseIn = 0.1;
    return true;
  }

  void stumble({required bool slip}) {
    _stumble = slip ? 0.6 : 0.25;
    aiming = false;
    _releaseIn = -1;
    playOnce(slip ? FighterAnim.slip : FighterAnim.hit);
  }

  /// Chilly snowballs slow Pip down unless Ice Guard is on.
  bool chill(double seconds) {
    if (chillGuardTime > 0) return false;
    _chill = seconds;
    return true;
  }

  void heal(double amount) => health = math.min(maxHealth, health + amount);

  @override
  void update(double dt) {
    _reload = math.max(0, _reload - dt);
    dodgeCooldown = math.max(0, dodgeCooldown - dt);
    _chill = math.max(0, _chill - dt);
    _stumble = math.max(0, _stumble - dt);
    shieldTime = math.max(0, shieldTime - dt);
    speedTime = math.max(0, speedTime - dt);
    chillGuardTime = math.max(0, chillGuardTime - dt);

    if (_releaseIn >= 0) {
      _releaseIn -= dt;
      if (_releaseIn < 0) {
        _reload = GameConstants.throwReload;
        game.battle.combat.playerThrow(handPosition, aimVelocity);
      }
    }
    _move(dt);
    advanceAnimation(dt);
  }

  void _move(double dt) {
    if (isDodging) {
      _dodgeTime -= dt;
      velocityX =
          _dodgeDirection *
          GameConstants.dodgeDistance /
          GameConstants.dodgeDuration;
      if (_dodgeTime <= 0) velocityX *= 0.3;
    } else {
      final locked = isDefeated || _stumble > 0 || !game.battle.isPlaying;
      final input = locked ? 0 : _moveInput;
      final top =
          GameConstants.playerSpeed *
          (aiming ? 0.45 : 1) *
          (_chill > 0 ? 0.5 : 1) *
          (speedTime > 0 ? speedFactor : 1);
      final target = input * top;
      final rate = input == 0
          ? GameConstants.playerDeceleration
          : GameConstants.playerAcceleration;
      final gap = target - velocityX;
      velocityX += gap.sign * math.min(gap.abs(), rate * dt);
      if (!aiming) turnTo(input);
    }

    final from = x;
    x = game.battle.movement.resolve(
      fromX: from,
      toX: from + velocityX * dt,
      halfWidth: halfWidth,
      minX: game.battle.playerMinX,
      maxX: game.battle.playerMaxX,
    );
    if ((x - from).abs() < 0.01 && velocityX.abs() > 1) velocityX = 0;

    if (!game.battle.isPlaying) return;
    final walking = velocityX.abs() > 25 && !isDodging;
    baseAnim = aiming
        ? FighterAnim.aim
        : walking
        ? FighterAnim.walk
        : FighterAnim.idle;
    _sinceStep += dt;
    if (walking && _sinceStep > 0.3) {
      _sinceStep = 0;
      game.callbacks.audio.play(Sfx.step, volume: 0.35);
      game.battle.particles.puff(x, y, count: 2, power: 0.3);
    }
  }

  @override
  void renderOverlay(Canvas canvas) {
    if (shieldTime > 0) drawOver(canvas, GameAssets.shield, 26);
    if (isChilled) drawOver(canvas, GameAssets.frost, 8);
  }
}
