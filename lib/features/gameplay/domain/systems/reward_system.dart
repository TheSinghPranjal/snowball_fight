import '../entities/battle_result.dart';
import '../entities/level_config.dart';

typedef RewardBreakdown = ({int base, int starBonus, int bonus, int total});

/// Turns battle outcomes into stars and coins.
abstract final class RewardSystem {
  static const int coinsPerNewStar = 10;
  static const int regionClearBonus = 100;

  /// Replays still pay a little, but never enough to need grinding.
  static const double replayFraction = 0.3;

  static int stars({
    required bool won,
    required double healthFraction,
    required double accuracy,
    required StarCriteria criteria,
  }) {
    if (!won) return 0;
    var stars = 1;
    if (healthFraction >= criteria.healthFraction) stars++;
    if (accuracy >= criteria.accuracy) stars++;
    return stars;
  }

  static RewardBreakdown coins({
    required LevelConfig level,
    required BattleResult result,
    required int previousStars,
  }) {
    if (!result.won) {
      // Losing never costs anything, and found coins are kept.
      final found = result.stats.bonusCoins;
      return (base: 0, starBonus: 0, bonus: found, total: found);
    }
    final first = previousStars == 0;
    final base = first
        ? level.coinReward
        : (level.coinReward * replayFraction).round();
    final newStars = (result.stars - previousStars).clamp(0, 3);
    final starBonus = newStars * coinsPerNewStar;
    final bonus =
        result.stats.bonusCoins +
        (first && level.isChampion ? regionClearBonus : 0);
    return (
      base: base,
      starBonus: starBonus,
      bonus: bonus,
      total: base + starBonus + bonus,
    );
  }
}
