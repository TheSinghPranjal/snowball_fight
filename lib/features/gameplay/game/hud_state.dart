import 'package:flutter/foundation.dart';

enum BattlePhase { intro, playing, won, lost }

enum TutorialStep { move, aim, adjust, throwIt, dodge, done }

@immutable
class HudEnemy {
  const HudEnemy(this.name, this.health, {required this.isBoss});

  final String name;

  /// 0..1 in steps of 1%.
  final double health;
  final bool isBoss;

  @override
  bool operator ==(Object other) =>
      other is HudEnemy &&
      other.name == name &&
      other.health == health &&
      other.isBoss == isBoss;

  @override
  int get hashCode => Object.hash(name, health, isBoss);
}

@immutable
class HudItem {
  const HudItem(this.id, this.quantity, this.cooldown, {required this.active});

  final String id;
  final int quantity;

  /// Remaining cooldown, 0..1.
  final double cooldown;
  final bool active;

  @override
  bool operator ==(Object other) =>
      other is HudItem &&
      other.id == id &&
      other.quantity == quantity &&
      other.cooldown == cooldown &&
      other.active == active;

  @override
  int get hashCode => Object.hash(id, quantity, cooldown, active);
}

/// What the Flutter HUD draws. Values are rounded, so the overlay only
/// rebuilds when something visible changes rather than on every frame.
@immutable
class HudState {
  const HudState({
    this.phase = BattlePhase.intro,
    this.playerHealth = 1,
    this.enemies = const [],
    this.enemiesTotal = 0,
    this.mana = 0,
    this.specialCooldown = 0,
    this.dodgeCooldown = 0,
    this.aiming = false,
    this.aimPower = 0,
    this.aimAngle = 0,
    this.hopDirection = 0,
    this.canThrow = true,
    this.items = const [],
    this.chilled = false,
    this.tutorial = TutorialStep.done,
  });

  final BattlePhase phase;
  final double playerHealth;

  /// Enemies still standing.
  final List<HudEnemy> enemies;
  final int enemiesTotal;
  final double mana;
  final double specialCooldown;
  final double dodgeCooldown;
  final bool aiming;

  /// Share of the full range, 0..1; only updated while aiming.
  final double aimPower;
  final double aimAngle;

  /// Which way low cover can be hopped, or 0.
  final int hopDirection;
  final bool canThrow;
  final List<HudItem> items;
  final bool chilled;
  final TutorialStep tutorial;

  static double round(double v, int steps) => (v * steps).ceil() / steps;

  @override
  bool operator ==(Object other) =>
      other is HudState &&
      other.phase == phase &&
      other.playerHealth == playerHealth &&
      listEquals(other.enemies, enemies) &&
      other.enemiesTotal == enemiesTotal &&
      other.mana == mana &&
      other.specialCooldown == specialCooldown &&
      other.dodgeCooldown == dodgeCooldown &&
      other.aiming == aiming &&
      other.aimPower == aimPower &&
      other.aimAngle == aimAngle &&
      other.hopDirection == hopDirection &&
      other.canThrow == canThrow &&
      listEquals(other.items, items) &&
      other.chilled == chilled &&
      other.tutorial == tutorial;

  @override
  int get hashCode => Object.hash(
    phase,
    playerHealth,
    Object.hashAll(enemies),
    enemiesTotal,
    mana,
    specialCooldown,
    dodgeCooldown,
    aiming,
    aimPower,
    aimAngle,
    hopDirection,
    canThrow,
    Object.hashAll(items),
    chilled,
    tutorial,
  );
}
