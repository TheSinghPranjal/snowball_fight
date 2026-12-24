/// Player-selectable difficulty. Scales fairness knobs, never adds surprises.
enum GameDifficulty {
  easy('Gentle', 0.6, 1.45, 1.25),
  normal('Classic', 1, 1, 1),
  hard('Brave', 1.3, 0.8, 0.9);

  const GameDifficulty(
    this.label,
    this.enemyDamage,
    this.enemyReaction,
    this.playerDamage,
  );

  final String label;

  /// Multiplies damage dealt by enemies.
  final double enemyDamage;

  /// Multiplies enemy thinking time (higher is slower and kinder).
  final double enemyReaction;

  /// Multiplies damage dealt by the player.
  final double playerDamage;
}
