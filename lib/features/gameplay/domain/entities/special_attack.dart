/// The three classic special attacks, one per mana level.
enum SpecialAttackType {
  aurora('Aurora', 1, 'Northern lights bonk everyone.'),
  iceDragon('Ice Dragon', 2, 'Freezes everyone for 8 seconds.'),
  icicleStorm('Icicle Storm', 3, 'Double bonk, and dizzy aim for 10 seconds.');

  const SpecialAttackType(this.label, this.manaCost, this.description);

  final String label;
  final int manaCost;
  final String description;
}

abstract final class SpecialAttackTuning {
  /// Standard area damage; Icicle Storm deals twice this.
  static const double standardDamage = 28;
  static const double auroraDamage = standardDamage;
  static const double iceDragonDamage = 10;
  static const double icicleDamage = standardDamage * 2;
  static const double freezeSeconds = 8;
  static const double confuseSeconds = 10;
  static const double confuseErrorMultiplier = 3.2;
  static const double cooldownSeconds = 6;
}
