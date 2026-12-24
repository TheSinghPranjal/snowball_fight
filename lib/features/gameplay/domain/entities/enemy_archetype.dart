/// Boss (and advanced enemy) attack shapes. Every one is telegraphed.
enum AttackPattern { lob, volley, rain, chill }

/// Data-driven description of an enemy family, loaded from `enemies.json`.
class EnemyArchetype {
  const EnemyArchetype({
    required this.id,
    required this.name,
    required this.sprite,
    required this.maxHealth,
    required this.moveSpeed,
    required this.reactionTime,
    required this.throwInterval,
    required this.aimTime,
    required this.flightTime,
    required this.accuracyError,
    required this.dodgeChance,
    required this.dodgeCooldown,
    required this.damage,
    required this.scale,
    required this.shieldChance,
    required this.powerVariance,
    required this.isBoss,
    required this.patterns,
  });

  factory EnemyArchetype.fromJson(Map<String, dynamic> j) {
    double d(String key, [double fallback = 0]) =>
        (j[key] as num?)?.toDouble() ?? fallback;
    return EnemyArchetype(
      id: j['id'] as String,
      name: j['name'] as String,
      sprite: j['sprite'] as String,
      maxHealth: d('maxHealth'),
      moveSpeed: d('moveSpeed'),
      reactionTime: d('reactionTime'),
      throwInterval: d('throwInterval'),
      aimTime: d('aimTime'),
      flightTime: d('flightTime'),
      accuracyError: d('accuracyError'),
      dodgeChance: d('dodgeChance'),
      dodgeCooldown: d('dodgeCooldown', 3),
      damage: d('damage'),
      scale: d('scale', 1),
      shieldChance: d('shieldChance'),
      powerVariance: d('powerVariance'),
      isBoss: j['isBoss'] as bool? ?? false,
      patterns: [
        for (final p in (j['patterns'] as List<dynamic>? ?? const ['lob']))
          AttackPattern.values.byName(p as String),
      ],
    );
  }

  final String id;
  final String name;
  final String sprite;
  final double maxHealth;
  final double moveSpeed;

  /// Seconds spent observing before choosing the next action.
  final double reactionTime;

  /// Seconds spent recovering after a throw.
  final double throwInterval;

  /// Telegraph length: how long the enemy visibly aims before throwing.
  final double aimTime;

  /// How long its snowballs stay in the air. Longer is easier to dodge.
  final double flightTime;

  /// Maximum horizontal miss, in world units.
  final double accuracyError;
  final double dodgeChance;
  final double dodgeCooldown;
  final double damage;
  final double scale;

  /// Chance to block (rather than dodge) an incoming ball: Penguin Pals.
  final double shieldChance;

  /// Fractional variation in flight time, giving mixed lob heights and speeds.
  final double powerVariance;
  final bool isBoss;
  final List<AttackPattern> patterns;
}
