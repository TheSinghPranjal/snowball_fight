import '../domain/entities/level_config.dart';
import '../domain/entities/enemy_archetype.dart';

/// Image paths relative to `assets/images/`.
abstract final class GameAssets {
  static String fighter(String id) => 'characters/$id.webp';
  static String sky(String region) => 'environments/${region}_sky.webp';
  static String far(String region) => 'environments/${region}_far.webp';
  static String mid(String region) => 'environments/${region}_mid.webp';
  static String ground(String region) => 'environments/${region}_ground.webp';
  static String tree(String region) => 'environments/${region}_tree.webp';
  static String obstacle(ObstacleType t) => 'environments/prop_${t.name}.webp';
  static String ball(String kind) => 'effects/ball_$kind.webp';

  static const cloud = 'environments/cloud.webp';
  static const soft = 'effects/soft.webp';
  static const flow = 'effects/flow.webp';
  static const lantern = 'environments/lantern.webp';
  static const rocks = [
    'environments/rock_snow.webp',
    'environments/rock_moss.webp',
  ];
  static const dragon = 'effects/dragon.webp';
  static const aurora = 'effects/aurora.webp';
  static const icicle = 'effects/icicle.webp';
  static const stormCloud = 'effects/storm_cloud.webp';
  static const frost = 'effects/frost.webp';
  static const shield = 'effects/shield.webp';
  static const coin = 'ui/coin.webp';

  static const ballKinds = [
    'normal',
    'mega',
    'rapid',
    'sticky',
    'rainbow',
    'chill',
  ];

  /// Only what one battle needs, to keep memory low.
  static List<String> forBattle(
    LevelConfig level,
    String heroId,
    Map<String, EnemyArchetype> archetypes,
  ) => {
    fighter(heroId),
    for (final e in level.enemies) fighter(archetypes[e.type]!.sprite),
    sky(level.background),
    far(level.background),
    mid(level.background),
    ground(level.background),
    tree(level.background),
    for (final o in level.objects) obstacle(o.type),
    if (level.enemies.any((e) => e.elevation > 0))
      obstacle(ObstacleType.platform),
    for (final k in ballKinds) ball(k),
    cloud,
    soft,
    flow,
    lantern,
    ...rocks,
    dragon,
    aurora,
    icicle,
    stormCloud,
    frost,
    shield,
    coin,
  }.toList();
}
