import 'dart:math' as math;

import '../entities/enemy_archetype.dart';

enum EnemyState {
  idle,
  observe,
  prepare,
  aim,
  throwing,
  move,
  dodge,
  recover,
  celebrate,
  defeated,
}

/// What an enemy can perceive on one tick.
class EnemyPerception {
  const EnemyPerception({
    required this.selfX,
    required this.minX,
    required this.maxX,
    required this.playerX,
    required this.playerVelocityX,
    required this.mayAttack,
    required this.healthFraction,
    this.threatId,
    this.threatImpactX = 0,
    this.threatTime = double.infinity,
  });

  final double selfX;
  final double minX;
  final double maxX;
  final double playerX;
  final double playerVelocityX;

  /// False while too many team-mates are already winding up a throw.
  final bool mayAttack;
  final double healthFraction;

  /// The player snowball about to land close by, if any.
  final int? threatId;
  final double threatImpactX;
  final double threatTime;
}

sealed class EnemyAction {
  const EnemyAction();
}

class StartPrepare extends EnemyAction {
  const StartPrepare(this.pattern);
  final AttackPattern pattern;
}

class ReleaseThrow extends EnemyAction {
  const ReleaseThrow(this.pattern, this.targetX, this.flightTime);
  final AttackPattern pattern;
  final double targetX;
  final double flightTime;
}

class StartDodge extends EnemyAction {
  const StartDodge(this.direction);
  final int direction;
}

class RaiseShield extends EnemyAction {
  const RaiseShield();
}

/// Engine-independent state machine that decides what one enemy does.
///
/// Flow: idle → observe → (move | prepare → aim → throwing → recover) → observe.
/// A nearby snowball can interrupt with a single dodge or block decision.
class EnemyBrain {
  EnemyBrain({
    required this.archetype,
    required math.Random random,
    this.reactionScale = 1,
    this.accuracyScale = 1,
    this.throwSpeedScale = 1,
  }) : _random = random,
       _timer = 0.6 + random.nextDouble() * 0.9;

  /// Snowballs never arrive faster than this, however hard the level is.
  static const double minFlightTime = 0.85;
  static const double prepareTime = 0.45;
  static const double throwTime = 0.3;
  static const double dodgeTime = 0.38;

  final EnemyArchetype archetype;
  final double reactionScale;
  final double accuracyScale;
  final double throwSpeedScale;
  final math.Random _random;

  EnemyState _state = EnemyState.idle;
  EnemyState get state => _state;

  double _timer;
  double _dodgeCooldown = 0;
  double _confusion = 1;
  double _moveTarget = 0;
  int? _judgedThreat;
  AttackPattern _pattern = AttackPattern.lob;
  int _attackCount = 0;

  double get moveTarget => _moveTarget;
  AttackPattern get pattern => _pattern;

  bool get isWindingUp =>
      _state == EnemyState.prepare || _state == EnemyState.aim;

  /// Multiplies aiming error; used by Icicle Storm. 1 is clear-headed.
  set confusion(double value) => _confusion = value;

  void defeat() => _state = EnemyState.defeated;
  void celebrate() {
    if (_state != EnemyState.defeated) _state = EnemyState.celebrate;
  }

  /// A solid hit cancels a wind-up, rewarding quick throws.
  void interrupt() {
    if (_state == EnemyState.defeated || _state == EnemyState.celebrate) return;
    _enter(EnemyState.recover, 0.7);
  }

  /// Lets a team-mate follow up sooner after a coordinated throw.
  void hurry() {
    if (_state == EnemyState.recover || _state == EnemyState.observe) {
      _timer = math.min(_timer, 0.35);
    }
  }

  void _enter(EnemyState next, double seconds) {
    _state = next;
    _timer = seconds;
  }

  /// Bosses think a little faster as their health drops.
  double _urgency(double healthFraction) =>
      archetype.isBoss ? 0.65 + 0.35 * healthFraction : 1;

  EnemyAction? update(double dt, EnemyPerception p) {
    if (_state == EnemyState.defeated || _state == EnemyState.celebrate) {
      return null;
    }
    _timer -= dt;
    _dodgeCooldown = math.max(0, _dodgeCooldown - dt);

    final reaction = _reactToThreat(p);
    if (reaction != null) return reaction;

    switch (_state) {
      case EnemyState.idle:
        if (_timer <= 0) _enter(EnemyState.observe, _observeTime(p));
      case EnemyState.observe:
        if (_timer <= 0) return _decide(p);
      case EnemyState.move:
        if (_timer <= 0 || (p.selfX - _moveTarget).abs() < 6) {
          _enter(EnemyState.observe, _observeTime(p) * 0.6);
        }
      case EnemyState.prepare:
        if (_timer <= 0) {
          _enter(EnemyState.aim, archetype.aimTime * _urgency(p.healthFraction));
        }
      case EnemyState.aim:
        if (_timer <= 0) {
          _enter(EnemyState.throwing, throwTime);
          return _plan(p);
        }
      case EnemyState.throwing:
        if (_timer <= 0) {
          _enter(
            EnemyState.recover,
            archetype.throwInterval *
                reactionScale *
                _urgency(p.healthFraction) *
                (0.8 + _random.nextDouble() * 0.4),
          );
        }
      case EnemyState.dodge:
        if (_timer <= 0) _enter(EnemyState.recover, 0.4);
      case EnemyState.recover:
        if (_timer <= 0) _enter(EnemyState.observe, _observeTime(p));
      case EnemyState.celebrate:
      case EnemyState.defeated:
        break;
    }
    return null;
  }

  double _observeTime(EnemyPerception p) =>
      archetype.reactionTime *
      reactionScale *
      _urgency(p.healthFraction) *
      (0.7 + _random.nextDouble() * 0.6);

  EnemyAction? _reactToThreat(EnemyPerception p) {
    final id = p.threatId;
    final free =
        _state == EnemyState.idle ||
        _state == EnemyState.observe ||
        _state == EnemyState.move ||
        _state == EnemyState.recover;
    if (id == null || !free || id == _judgedThreat || p.threatTime > 0.5) {
      return null;
    }
    // Decide exactly once per snowball so the odds match the config.
    _judgedThreat = id;
    if (_random.nextDouble() < archetype.shieldChance) {
      _enter(EnemyState.recover, 0.8);
      return const RaiseShield();
    }
    if (_dodgeCooldown > 0 || _random.nextDouble() >= archetype.dodgeChance) {
      return null;
    }
    _dodgeCooldown = archetype.dodgeCooldown;
    var direction = p.threatImpactX >= p.selfX ? -1 : 1;
    if (p.selfX + direction * 100 < p.minX) direction = 1;
    if (p.selfX + direction * 100 > p.maxX) direction = -1;
    _enter(EnemyState.dodge, dodgeTime);
    return StartDodge(direction);
  }

  EnemyAction? _decide(EnemyPerception p) {
    final roams = archetype.moveSpeed > 0 && p.maxX - p.minX > 60;
    final wantsToMove = _random.nextDouble() < (p.mayAttack ? 0.3 : 0.75);
    if (roams && wantsToMove) {
      _moveTarget = p.minX + _random.nextDouble() * (p.maxX - p.minX);
      _enter(EnemyState.move, 2.2);
      return null;
    }
    if (!p.mayAttack) {
      _enter(EnemyState.observe, 0.35);
      return null;
    }
    _pattern = _choosePattern(p.healthFraction);
    _enter(EnemyState.prepare, prepareTime);
    return StartPrepare(_pattern);
  }

  /// Bosses unlock one more pattern at each health threshold and cycle them,
  /// so children can learn the rhythm.
  AttackPattern _choosePattern(double healthFraction) {
    final all = archetype.patterns;
    if (all.length == 1) return all.first;
    final lost = 1 - healthFraction;
    final available = math.min(all.length, 2 + (lost * all.length).floor());
    return all[_attackCount++ % available];
  }

  ReleaseThrow _plan(EnemyPerception p) {
    final variance =
        1 + (_random.nextDouble() * 2 - 1) * archetype.powerVariance;
    final flight = math.max(
      minFlightTime,
      archetype.flightTime * variance / throwSpeedScale,
    );
    final error =
        (_random.nextDouble() * 2 - 1) *
        archetype.accuracyError *
        accuracyScale *
        _confusion;
    // Advanced throwers lead a moving player slightly, never perfectly.
    final lead = p.playerVelocityX * flight * archetype.powerVariance;
    return ReleaseThrow(_pattern, p.playerX + lead + error, flight);
  }
}
