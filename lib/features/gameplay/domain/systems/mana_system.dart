import '../entities/special_attack.dart';

/// Three-level mana pool charged by ordinary play.
class ManaSystem {
  ManaSystem({required Set<SpecialAttackType> unlocked})
    : _unlocked = Set.unmodifiable(unlocked);

  static const double maxMana = 3;
  static const double perHit = 0.34;
  static const double perDodge = 0.25;
  static const double perHitTaken = 0.12;

  final Set<SpecialAttackType> _unlocked;
  double _mana = 0;
  double _cooldown = 0;

  double get mana => _mana;
  int get level => (_mana + 1e-6).floor();
  double get cooldown => _cooldown;

  bool isUnlocked(SpecialAttackType type) => _unlocked.contains(type);

  bool canCast(SpecialAttackType type) =>
      isUnlocked(type) && _cooldown <= 0 && level >= type.manaCost;

  void add(double amount) => _mana = (_mana + amount).clamp(0, maxMana).toDouble();

  void update(double dt) {
    if (_cooldown > 0) _cooldown = (_cooldown - dt).clamp(0, double.infinity).toDouble();
  }

  /// Spends mana and starts the cooldown. Returns false if not allowed.
  bool trySpend(SpecialAttackType type) {
    if (!canCast(type)) return false;
    _mana = (_mana - type.manaCost).clamp(0, maxMana).toDouble();
    _cooldown = SpecialAttackTuning.cooldownSeconds;
    return true;
  }
}
