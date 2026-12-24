/// Counters collected while a battle runs. They feed stars and missions.
class BattleStats {
  int throws = 0;
  int hits = 0;
  int dodges = 0;
  int longHits = 0;
  int hitsTaken = 0;
  int defensiveItemsUsed = 0;
  int bonusCoins = 0;
  final Map<String, int> specialsUsed = {};

  /// Share of throws that hit; 0 when nothing was thrown.
  double get accuracy => throws == 0 ? 0 : (hits / throws).clamp(0, 1).toDouble();
}

class BattleResult {
  const BattleResult({
    required this.sessionId,
    required this.levelId,
    required this.won,
    required this.healthFraction,
    required this.stats,
    required this.stars,
  });

  /// Unique per attempt; makes reward claiming idempotent.
  final String sessionId;
  final String levelId;
  final bool won;
  final double healthFraction;
  final BattleStats stats;
  final int stars;
}
