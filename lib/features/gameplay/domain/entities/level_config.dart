import 'enemy_archetype.dart';

enum VictoryCondition { defeatAll, defeatChampion }

enum ObstacleType { snowPile, fence, snowman, iceBlock, crate, stump, igloo, platform }

class EnemyPlacement {
  const EnemyPlacement({required this.type, required this.x, this.elevation = 0});

  factory EnemyPlacement.fromJson(Map<String, dynamic> j) => EnemyPlacement(
    type: j['type'] as String,
    x: (j['x'] as num).toDouble(),
    elevation: (j['elevation'] as num?)?.toDouble() ?? 0,
  );

  final String type;
  final double x;

  /// Height of the ice platform the enemy stands on; 0 means the ground.
  final double elevation;
}

class ObstaclePlacement {
  const ObstaclePlacement({required this.type, required this.x});

  factory ObstaclePlacement.fromJson(Map<String, dynamic> j) =>
      ObstaclePlacement(
        type: ObstacleType.values.byName(j['type'] as String),
        x: (j['x'] as num).toDouble(),
      );

  final ObstacleType type;
  final double x;
}

class StarCriteria {
  const StarCriteria({required this.healthFraction, required this.accuracy});

  factory StarCriteria.fromJson(Map<String, dynamic> j) => StarCriteria(
    healthFraction: (j['healthFraction'] as num).toDouble(),
    accuracy: (j['accuracy'] as num).toDouble(),
  );

  final double healthFraction;
  final double accuracy;
}

class LevelConfig {
  const LevelConfig({
    required this.id,
    required this.regionId,
    required this.index,
    required this.name,
    required this.background,
    required this.worldWidth,
    required this.playerStartX,
    required this.enemies,
    required this.objects,
    required this.enemyHealthScale,
    required this.enemyThrowSpeedScale,
    required this.enemyReactionScale,
    required this.enemyAccuracyScale,
    required this.maxAttackers,
    required this.allowedItems,
    required this.victory,
    required this.objective,
    required this.coinReward,
    required this.stars,
    required this.isChampion,
    required this.unlocksSpecial,
    required this.tutorial,
  });

  factory LevelConfig.fromJson(Map<String, dynamic> j) {
    double d(String key, double fallback) =>
        (j[key] as num?)?.toDouble() ?? fallback;
    return LevelConfig(
      id: j['id'] as String,
      regionId: j['regionId'] as String,
      index: j['index'] as int,
      name: j['name'] as String,
      background: j['background'] as String,
      worldWidth: d('worldWidth', 1560),
      playerStartX: d('playerStartX', 240),
      enemies: [
        for (final e in j['enemies'] as List<dynamic>)
          EnemyPlacement.fromJson(e as Map<String, dynamic>),
      ],
      objects: [
        for (final o in j['objects'] as List<dynamic>? ?? const [])
          ObstaclePlacement.fromJson(o as Map<String, dynamic>),
      ],
      enemyHealthScale: d('enemyHealthScale', 1),
      enemyThrowSpeedScale: d('enemyThrowSpeedScale', 1),
      enemyReactionScale: d('enemyReactionScale', 1),
      enemyAccuracyScale: d('enemyAccuracyScale', 1),
      maxAttackers: j['maxAttackers'] as int? ?? 1,
      allowedItems: (j['allowedItems'] as List<dynamic>?)?.cast<String>(),
      victory: VictoryCondition.values.byName(
        j['victory'] as String? ?? 'defeatAll',
      ),
      objective: j['objective'] as String,
      coinReward: j['coinReward'] as int,
      stars: StarCriteria.fromJson(j['stars'] as Map<String, dynamic>),
      isChampion: j['isChampion'] as bool? ?? false,
      unlocksSpecial: j['unlocksSpecial'] as String?,
      tutorial: j['tutorial'] as bool? ?? false,
    );
  }

  final String id;
  final String regionId;
  final int index;
  final String name;
  final String background;
  final double worldWidth;
  final double playerStartX;
  final List<EnemyPlacement> enemies;
  final List<ObstaclePlacement> objects;
  final double enemyHealthScale;

  /// Above 1 shortens snowball flight time.
  final double enemyThrowSpeedScale;

  /// Above 1 makes enemies think for longer.
  final double enemyReactionScale;

  /// Above 1 makes enemies miss by more.
  final double enemyAccuracyScale;

  /// How many enemies may wind up a throw at the same moment.
  final int maxAttackers;

  /// `null` allows every item.
  final List<String>? allowedItems;
  final VictoryCondition victory;
  final String objective;
  final int coinReward;
  final StarCriteria stars;
  final bool isChampion;
  final String? unlocksSpecial;
  final bool tutorial;
}

class RegionConfig {
  const RegionConfig({
    required this.id,
    required this.name,
    required this.team,
    required this.championName,
    required this.description,
    required this.background,
    required this.levels,
  });

  factory RegionConfig.fromJson(Map<String, dynamic> j) => RegionConfig(
    id: j['id'] as String,
    name: j['name'] as String,
    team: j['team'] as String,
    championName: j['championName'] as String,
    description: j['description'] as String,
    background: j['background'] as String,
    levels: [
      for (final l in j['levels'] as List<dynamic>)
        LevelConfig.fromJson(l as Map<String, dynamic>),
    ],
  );

  final String id;
  final String name;
  final String team;
  final String championName;
  final String description;
  final String background;
  final List<LevelConfig> levels;
}

/// The whole campaign plus the enemy catalogue it refers to.
class Campaign {
  Campaign({required this.regions, required this.archetypes})
    : levels = [for (final r in regions) ...r.levels] {
    for (final level in levels) {
      for (final e in level.enemies) {
        if (!archetypes.containsKey(e.type)) {
          throw FormatException('Level ${level.id} uses unknown enemy ${e.type}');
        }
      }
    }
  }

  final List<RegionConfig> regions;
  final Map<String, EnemyArchetype> archetypes;

  /// Every level in play order.
  final List<LevelConfig> levels;

  LevelConfig? levelById(String id) {
    for (final l in levels) {
      if (l.id == id) return l;
    }
    return null;
  }

  RegionConfig regionOf(LevelConfig level) =>
      regions.firstWhere((r) => r.id == level.regionId);

  LevelConfig? nextAfter(String id) {
    final i = levels.indexWhere((l) => l.id == id);
    return i < 0 || i + 1 >= levels.length ? null : levels[i + 1];
  }

  /// Levels open one after another, across region borders.
  bool isUnlocked(LevelConfig level, Set<String> completed) {
    final i = levels.indexOf(level);
    return i == 0 ||
        completed.contains(level.id) ||
        completed.contains(levels[i - 1].id);
  }

  bool isRegionUnlocked(RegionConfig region, Set<String> completed) =>
      isUnlocked(region.levels.first, completed);
}
