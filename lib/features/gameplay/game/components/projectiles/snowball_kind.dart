/// Snowball varieties: size, weight and what they do on impact.
enum SnowballKind {
  normal(radius: 17, damage: 1),
  mega(radius: 34, damage: 2),
  rapid(radius: 15, damage: 1, speed: 1.3),
  sticky(radius: 20, damage: 0.8),
  rainbow(radius: 22, damage: 1.5, splashRadius: 190),
  chill(radius: 18, damage: 0.9);

  const SnowballKind({
    required this.radius,
    required this.damage,
    this.speed = 1,
    this.splashRadius = 0,
  });

  final double radius;

  /// Multiplies the thrower's base damage.
  final double damage;

  /// Time runs this much faster along the same arc, so the ball arrives
  /// sooner but still lands exactly where the aim guide points.
  final double speed;
  final double splashRadius;
}
