import 'dart:math' as math;

import '../gameplay/domain/entities/battle_result.dart';

/// Things a battle can count. Missions and achievements both read these.
enum GameCounter {
  hits,
  wins,
  dodges,
  specials,
  noDefenseWins,
  longHits,
  auroras,
  iceDragons,
  champions,
  threeStars,
}

class Mission {
  const Mission(this.id, this.title, this.counter, this.goal, this.reward);

  final String id;
  final String title;
  final GameCounter counter;
  final int goal;
  final int reward;
}

class Achievement {
  const Achievement(
    this.id,
    this.title,
    this.description,
    this.counter,
    this.goal,
    this.reward,
  );

  final String id;
  final String title;
  final String description;
  final GameCounter counter;
  final int goal;
  final int reward;
}

abstract final class MissionCatalog {
  static const int missionsPerDay = 3;

  static const missions = <Mission>[
    Mission('hit5', 'Hit 5 snowballs', GameCounter.hits, 5, 15),
    Mission('win2', 'Win 2 battles', GameCounter.wins, 2, 25),
    Mission('dodge3', 'Dodge 3 snowballs', GameCounter.dodges, 3, 20),
    Mission('special1', 'Use 1 special attack', GameCounter.specials, 1, 20),
    Mission(
      'brave1',
      'Win without a defence item',
      GameCounter.noDefenseWins,
      1,
      25,
    ),
    Mission('long2', 'Land 2 long throws', GameCounter.longHits, 2, 20),
  ];

  static const achievements = <Achievement>[
    Achievement('first_snowball', 'First Snowball', 'Hit someone with a snowball.', GameCounter.hits, 1, 10),
    Achievement('perfect_throw', 'Perfect Throw', 'Land 10 long throws.', GameCounter.longHits, 10, 30),
    Achievement('snowball_champion', 'Snowball Champion', 'Win 20 battles.', GameCounter.wins, 20, 60),
    Achievement('master_dodger', 'Master Dodger', 'Dodge 30 snowballs.', GameCounter.dodges, 30, 50),
    Achievement('aurora_expert', 'Aurora Expert', 'Cast Aurora 5 times.', GameCounter.auroras, 5, 40),
    Achievement('ice_dragon_hero', 'Ice Dragon Hero', 'Call the Ice Dragon 5 times.', GameCounter.iceDragons, 5, 50),
    Achievement('star_collector', 'Star Collector', 'Win 10 battles with 3 stars.', GameCounter.threeStars, 10, 60),
    Achievement('four_regions', 'Four Regions Completed', 'Beat all four champions.', GameCounter.champions, 4, 200),
  ];

  /// The same three missions all day for a given `yyyy-mm-dd` [day].
  static List<Mission> forDay(String day) {
    final seed = day.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x3fffffff);
    // Specials are not unlocked at first, so missions never depend on just
    // one of them: the other two are always achievable by playing.
    final pool = [...missions]..shuffle(math.Random(seed));
    return pool.take(missionsPerDay).toList();
  }

  /// Converts one finished battle into counter increments.
  ///
  /// [firstChampionWin] is true only the first time a champion is beaten.
  static Map<GameCounter, int> countersFrom(
    BattleResult r, {
    required bool firstChampionWin,
  }) {
    int special(String name) => r.stats.specialsUsed[name] ?? 0;
    return {
      GameCounter.hits: r.stats.hits,
      GameCounter.dodges: r.stats.dodges,
      GameCounter.longHits: r.stats.longHits,
      GameCounter.specials: r.stats.specialsUsed.values.fold(0, (a, b) => a + b),
      GameCounter.auroras: special('aurora'),
      GameCounter.iceDragons: special('iceDragon'),
      GameCounter.wins: r.won ? 1 : 0,
      GameCounter.noDefenseWins:
          r.won && r.stats.defensiveItemsUsed == 0 ? 1 : 0,
      GameCounter.threeStars: r.stars == 3 ? 1 : 0,
      GameCounter.champions: firstChampionWin ? 1 : 0,
    };
  }
}

/// Seven gentle gifts. Missing a day never resets anything.
abstract final class DailyRewards {
  static const coins = [20, 25, 30, 35, 40, 50, 80];
  static const Map<int, String> bonusItems = {
    2: 'health_cocoa',
    4: 'rapid_snowball',
    6: 'mega_snowball',
  };
}
