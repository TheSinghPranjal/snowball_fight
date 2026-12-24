import '../../features/gameplay/domain/entities/game_item.dart';

/// Immutable snapshot of everything the player has earned.
///
/// Stored as versioned JSON. Unknown fields are ignored and missing ones fall
/// back to defaults, so old saves always open.
class SaveData {
  const SaveData({
    this.playerName = 'Snow Star',
    this.heroId = 'pip',
    this.coins = startingCoins,
    this.inventory = const {'health_cocoa': 1, 'mega_snowball': 1},
    this.equipped = const ['mega_snowball', 'health_cocoa'],
    this.levelStars = const {},
    this.lastLevelId,
    this.tutorialDone = false,
    this.lastRewardedSession,
    this.dailyIndex = 0,
    this.lastDailyClaim,
    this.missionDay,
    this.missionProgress = const {},
    this.claimedMissions = const [],
    this.counters = const {},
    this.achievements = const [],
  });

  factory SaveData.fromJson(Map<String, dynamic> raw) {
    final j = _migrate(raw);
    const d = SaveData();
    Map<String, int> ints(String key, [Map<String, int> fallback = const {}]) {
      final m = j[key];
      if (m is! Map) return fallback;
      return {
        for (final e in m.entries)
          if (e.value is num) e.key as String: (e.value as num).toInt(),
      };
    }

    List<String> strings(String key, [List<String> fallback = const []]) {
      final l = j[key];
      return l is List ? l.whereType<String>().toList() : fallback;
    }

    // A field of the wrong type falls back too, instead of losing the save.
    T? as<T>(String key) => j[key] is T ? j[key] as T : null;

    return SaveData(
      playerName: as<String>('playerName') ?? d.playerName,
      heroId: as<String>('heroId') ?? d.heroId,
      coins: (as<num>('coins')?.toInt() ?? d.coins).clamp(0, 9999999),
      inventory: {
        for (final e in ints('inventory', d.inventory).entries)
          if (ItemCatalog.byId(e.key) != null && e.value > 0) e.key: e.value,
      },
      equipped: [
        for (final id in strings('equipped', d.equipped))
          if (ItemCatalog.byId(id) != null) id,
      ],
      levelStars: ints('levelStars'),
      lastLevelId: as<String>('lastLevelId'),
      tutorialDone: as<bool>('tutorialDone') ?? false,
      lastRewardedSession: as<String>('lastRewardedSession'),
      dailyIndex: as<num>('dailyIndex')?.toInt() ?? 0,
      lastDailyClaim: as<String>('lastDailyClaim'),
      missionDay: as<String>('missionDay'),
      missionProgress: ints('missionProgress'),
      claimedMissions: strings('claimedMissions'),
      counters: ints('counters'),
      achievements: strings('achievements'),
    );
  }

  static const int currentVersion = 2;
  static const int startingCoins = 60;

  /// Upgrades older layouts one version at a time.
  static Map<String, dynamic> _migrate(Map<String, dynamic> raw) {
    final j = Map<String, dynamic>.of(raw);
    final stored = j['version'];
    var version = stored is num ? stored.toInt() : 1;
    if (version < 2) {
      // v1 stored a plain list of finished levels, before stars existed.
      final completed = j.remove('completedLevels');
      if (completed is List && j['levelStars'] == null) {
        j['levelStars'] = {for (final id in completed.whereType<String>()) id: 1};
      }
      version = 2;
    }
    j['version'] = version;
    return j;
  }

  final String playerName;
  final String heroId;
  final int coins;

  /// Item id → quantity. Equipment has quantity 1 once owned.
  final Map<String, int> inventory;

  /// Items carried into battle, in tray order.
  final List<String> equipped;

  /// Level id → best stars. A level is completed when it is present.
  final Map<String, int> levelStars;
  final String? lastLevelId;
  final bool tutorialDone;

  /// Session id of the last battle that paid out, so it cannot pay twice.
  final String? lastRewardedSession;
  final int dailyIndex;
  final String? lastDailyClaim;
  final String? missionDay;
  final Map<String, int> missionProgress;
  final List<String> claimedMissions;

  /// Lifetime totals used by achievements.
  final Map<String, int> counters;
  final List<String> achievements;

  Set<String> get completedLevels => levelStars.keys.toSet();
  int get totalStars => levelStars.values.fold(0, (a, b) => a + b);
  int quantityOf(String itemId) => inventory[itemId] ?? 0;

  SaveData copyWith({
    String? playerName,
    String? heroId,
    int? coins,
    Map<String, int>? inventory,
    List<String>? equipped,
    Map<String, int>? levelStars,
    String? lastLevelId,
    bool? tutorialDone,
    String? lastRewardedSession,
    int? dailyIndex,
    String? lastDailyClaim,
    String? missionDay,
    Map<String, int>? missionProgress,
    List<String>? claimedMissions,
    Map<String, int>? counters,
    List<String>? achievements,
  }) => SaveData(
    playerName: playerName ?? this.playerName,
    heroId: heroId ?? this.heroId,
    coins: coins ?? this.coins,
    inventory: inventory ?? this.inventory,
    equipped: equipped ?? this.equipped,
    levelStars: levelStars ?? this.levelStars,
    lastLevelId: lastLevelId ?? this.lastLevelId,
    tutorialDone: tutorialDone ?? this.tutorialDone,
    lastRewardedSession: lastRewardedSession ?? this.lastRewardedSession,
    dailyIndex: dailyIndex ?? this.dailyIndex,
    lastDailyClaim: lastDailyClaim ?? this.lastDailyClaim,
    missionDay: missionDay ?? this.missionDay,
    missionProgress: missionProgress ?? this.missionProgress,
    claimedMissions: claimedMissions ?? this.claimedMissions,
    counters: counters ?? this.counters,
    achievements: achievements ?? this.achievements,
  );

  Map<String, dynamic> toJson() => {
    'version': currentVersion,
    'playerName': playerName,
    'heroId': heroId,
    'coins': coins,
    'inventory': inventory,
    'equipped': equipped,
    'levelStars': levelStars,
    'lastLevelId': lastLevelId,
    'tutorialDone': tutorialDone,
    'lastRewardedSession': lastRewardedSession,
    'dailyIndex': dailyIndex,
    'lastDailyClaim': lastDailyClaim,
    'missionDay': missionDay,
    'missionProgress': missionProgress,
    'claimedMissions': claimedMissions,
    'counters': counters,
    'achievements': achievements,
  };
}
