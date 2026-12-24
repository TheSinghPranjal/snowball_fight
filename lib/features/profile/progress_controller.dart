import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/constants/game_constants.dart';
import '../../app/providers.dart';
import '../../core/utils/day_key.dart';
import '../../data/models/save_data.dart';
import '../gameplay/domain/entities/battle_result.dart';
import '../gameplay/domain/entities/game_item.dart';
import '../gameplay/domain/entities/special_attack.dart';
import '../gameplay/domain/systems/reward_system.dart';
import '../missions/mission_catalog.dart';

enum PurchaseOutcome { bought, notEnoughCoins, locked, alreadyOwned }

/// What the victory or defeat screen shows after a battle is recorded.
class BattleRewards {
  const BattleRewards({
    required this.coins,
    required this.newAchievements,
    this.unlockedSpecial,
  });

  final RewardBreakdown coins;
  final List<Achievement> newAchievements;
  final SpecialAttackType? unlockedSpecial;
}

/// Single owner of the save. Every change is written straight away.
class ProgressController extends Notifier<SaveData> {
  Future<void> _pendingWrite = Future.value();

  @override
  SaveData build() {
    final json = ref.watch(saveStoreProvider).read();
    return json == null ? const SaveData() : SaveData.fromJson(json);
  }

  /// Completes when everything changed so far is on disk.
  Future<void> flush() => _pendingWrite;

  void _commit(SaveData next) {
    state = next;
    final json = next.toJson();
    final store = ref.read(saveStoreProvider);
    // Writes are chained so an older snapshot can never land last.
    _pendingWrite = _pendingWrite
        .then((_) => store.write(json))
        .catchError((Object e) {
          // Play goes on; the next change writes everything again.
          if (kDebugMode) debugPrint('Progress not saved: $e');
        });
    unawaited(_pendingWrite);
  }

  String get _today => dayKey(ref.read(clockProvider)());

  // ---- Battles -------------------------------------------------------------

  /// Records a battle exactly once and returns its rewards.
  ///
  /// Calling again with the same session returns null and changes nothing.
  BattleRewards? recordBattle(BattleResult result) {
    if (state.lastRewardedSession == result.sessionId) return null;
    final campaign = ref.read(campaignProvider);
    final level = campaign.levelById(result.levelId)!;
    final previous = state.levelStars[level.id] ?? 0;
    final coins = RewardSystem.coins(
      level: level,
      result: result,
      previousStars: previous,
    );
    final increments = MissionCatalog.countersFrom(
      result,
      firstChampionWin: result.won && level.isChampion && previous == 0,
    );

    final counters = Map.of(state.counters);
    final fresh = state.missionDay == _today;
    final missions = fresh ? Map.of(state.missionProgress) : <String, int>{};
    for (final e in increments.entries) {
      if (e.value == 0) continue;
      counters.update(e.key.name, (v) => v + e.value, ifAbsent: () => e.value);
      missions.update(e.key.name, (v) => v + e.value, ifAbsent: () => e.value);
    }

    final unlocked = [
      for (final a in MissionCatalog.achievements)
        if (!state.achievements.contains(a.id) &&
            (counters[a.counter.name] ?? 0) >= a.goal)
          a,
    ];
    final next = result.won ? campaign.nextAfter(level.id) : null;
    _commit(
      state.copyWith(
        coins:
            state.coins +
            coins.total +
            unlocked.fold<int>(0, (sum, a) => sum + a.reward),
        levelStars: result.won
            ? {
                ...state.levelStars,
                level.id: result.stars > previous ? result.stars : previous,
              }
            : null,
        lastLevelId: next?.id ?? level.id,
        tutorialDone: state.tutorialDone || (level.tutorial && result.won),
        lastRewardedSession: result.sessionId,
        counters: counters,
        missionDay: _today,
        missionProgress: missions,
        claimedMissions: fresh ? null : const [],
        achievements: [...state.achievements, for (final a in unlocked) a.id],
      ),
    );
    return BattleRewards(
      coins: coins,
      newAchievements: unlocked,
      unlockedSpecial: result.won && previous == 0
          ? SpecialAttackType.values.asNameMap()[level.unlocksSpecial]
          : null,
    );
  }

  Set<SpecialAttackType> get unlockedSpecials => {
    for (final level in ref.read(campaignProvider).levels)
      if (level.unlocksSpecial != null && state.levelStars.containsKey(level.id))
        SpecialAttackType.values.byName(level.unlocksSpecial!),
  };

  // ---- Shop and inventory --------------------------------------------------

  bool isItemUnlocked(GameItem item) =>
      item.unlockLevelId == null ||
      state.levelStars.containsKey(item.unlockLevelId);

  PurchaseOutcome buy(GameItem item) {
    if (!isItemUnlocked(item)) return PurchaseOutcome.locked;
    if (item.isPermanent && state.quantityOf(item.id) > 0) {
      return PurchaseOutcome.alreadyOwned;
    }
    if (state.coins < item.price) return PurchaseOutcome.notEnoughCoins;
    final autoEquip =
        !state.equipped.contains(item.id) &&
        (item.isPermanent || _bagCount(state.equipped) < GameConstants.battleBagSize);
    _commit(
      state.copyWith(
        coins: state.coins - item.price,
        inventory: {
          ...state.inventory,
          item.id: state.quantityOf(item.id) + item.packSize,
        },
        equipped: autoEquip ? [...state.equipped, item.id] : null,
      ),
    );
    return PurchaseOutcome.bought;
  }

  static int _bagCount(List<String> ids) =>
      ids.where((id) => !(ItemCatalog.byId(id)?.isPermanent ?? true)).length;

  /// Returns false when the battle bag is already full.
  bool toggleEquipped(GameItem item) {
    if (state.equipped.contains(item.id)) {
      _commit(
        state.copyWith(
          equipped: [
            for (final id in state.equipped)
              if (id != item.id) id,
          ],
        ),
      );
      return true;
    }
    if (state.quantityOf(item.id) <= 0) return false;
    if (!item.isPermanent &&
        _bagCount(state.equipped) >= GameConstants.battleBagSize) {
      return false;
    }
    _commit(state.copyWith(equipped: [...state.equipped, item.id]));
    return true;
  }

  /// Called when an item is used in battle, so leaving early cannot refund it.
  void consume(String itemId) {
    final left = state.quantityOf(itemId) - 1;
    if (left < 0) return;
    final inventory = Map.of(state.inventory);
    if (left == 0) {
      inventory.remove(itemId);
    } else {
      inventory[itemId] = left;
    }
    _commit(
      state.copyWith(
        inventory: inventory,
        equipped: left == 0
            ? [
                for (final id in state.equipped)
                  if (id != itemId) id,
              ]
            : null,
      ),
    );
  }

  // ---- Missions and gifts --------------------------------------------------

  List<Mission> get todaysMissions => MissionCatalog.forDay(_today);

  int missionProgress(Mission m) => state.missionDay == _today
      ? (state.missionProgress[m.counter.name] ?? 0).clamp(0, m.goal)
      : 0;

  bool isMissionClaimed(Mission m) =>
      state.missionDay == _today && state.claimedMissions.contains(m.id);

  bool claimMission(Mission m) {
    if (!todaysMissions.contains(m) ||
        isMissionClaimed(m) ||
        missionProgress(m) < m.goal) {
      return false;
    }
    _commit(
      state.copyWith(
        coins: state.coins + m.reward,
        claimedMissions: [...state.claimedMissions, m.id],
      ),
    );
    return true;
  }

  bool get canClaimDaily => state.lastDailyClaim != _today;

  bool claimDaily() {
    if (!canClaimDaily) return false;
    final i = state.dailyIndex % DailyRewards.coins.length;
    final item = DailyRewards.bonusItems[i];
    _commit(
      state.copyWith(
        coins: state.coins + DailyRewards.coins[i],
        inventory: item == null
            ? null
            : {...state.inventory, item: state.quantityOf(item) + 1},
        dailyIndex: state.dailyIndex + 1,
        lastDailyClaim: _today,
      ),
    );
    return true;
  }

  // ---- Profile -------------------------------------------------------------

  void setName(String name) => _commit(state.copyWith(playerName: name));
  void setHero(String heroId) => _commit(state.copyWith(heroId: heroId));

  /// Starts a new game. Only reachable from the grown-ups area.
  void reset() => _commit(const SaveData());
}
