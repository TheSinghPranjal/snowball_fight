import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:snowball_fight/app/providers.dart';
import 'package:snowball_fight/core/storage/save_store.dart';
import 'package:snowball_fight/data/models/save_data.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/battle_result.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/game_item.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/special_attack.dart';
import 'package:snowball_fight/features/profile/progress_controller.dart';

import '../helpers/battle_harness.dart';

class _FlakyStore extends MemorySaveStore {
  bool full = true;

  @override
  Future<void> write(Map<String, dynamic> value) async =>
      full ? throw const FileSystemException('disk full') : super.write(value);
}

void main() {
  late MemorySaveStore store;
  late DateTime now;
  late ProviderContainer c;

  ProviderContainer open() => ProviderContainer(overrides: [
    campaignProvider.overrideWithValue(loadCampaign()),
    saveStoreProvider.overrideWithValue(store),
    clockProvider.overrideWithValue(() => now),
  ]);
  setUp(() {
    store = MemorySaveStore();
    now = DateTime(2026, 12, 24, 10);
    c = open();
  });
  tearDown(() => c.dispose());

  ProgressController p() => c.read(progressProvider.notifier);
  SaveData save() => c.read(progressProvider);
  BattleResult win(String level, {String id = 'a', int stars = 3, int hits = 5}) => BattleResult(
    sessionId: id, levelId: level, won: true, healthFraction: 1, stars: stars,
    stats: BattleStats()..hits = hits..throws = hits..dodges = 3);

  test('a battle pays exactly once, even after a restart', () async {
    expect(p().recordBattle(win('w1_l01')), isNotNull);
    final coins = save().coins;
    expect(p().recordBattle(win('w1_l01')), isNull);
    await p().flush();
    c.dispose();
    c = open();
    expect(save().coins, coins);
    expect(save().levelStars, {'w1_l01': 3});
    expect(save().lastLevelId, 'w1_l02');
    expect(p().recordBattle(win('w1_l01')), isNull);
  });

  test('a worse replay keeps the best stars', () {
    p().recordBattle(win('w1_l01'));
    p().recordBattle(win('w1_l01', id: 'b', stars: 1));
    expect(save().levelStars['w1_l01'], 3);
  });

  test('specials unlock from their levels', () {
    expect(p().unlockedSpecials, isEmpty);
    final r = p().recordBattle(win('w1_l05'))!;
    expect(r.unlockedSpecial, SpecialAttackType.aurora);
    expect(p().unlockedSpecials, {SpecialAttackType.aurora});
  });

  test('shop: price, stock, limits and locks', () async {
    final cocoa = ItemCatalog.byId('health_cocoa')!, mittens = ItemCatalog.byId('warm_mittens')!;
    expect(p().buy(cocoa), PurchaseOutcome.bought);
    expect(save().coins, SaveData.startingCoins - 25);
    expect(save().quantityOf('health_cocoa'), 2);
    p().buy(cocoa);
    expect(p().buy(cocoa), PurchaseOutcome.notEnoughCoins);
    expect(save().coins, 10);
    expect(p().buy(mittens), PurchaseOutcome.locked);
    await p().flush();
    expect(store.data!['coins'], 10);
  });

  test('bag holds four; equipment is extra', () {
    store.data = const SaveData(
      inventory: {'mega_snowball': 1, 'rapid_snowball': 1, 'health_cocoa': 1, 'snow_boots': 1, 'ice_guard': 1, 'warm_mittens': 1},
      equipped: ['mega_snowball', 'rapid_snowball', 'health_cocoa', 'snow_boots'],
    ).toJson();
    expect(p().toggleEquipped(ItemCatalog.byId('ice_guard')!), isFalse);
    expect(p().toggleEquipped(ItemCatalog.byId('warm_mittens')!), isTrue);
    p().consume('snow_boots');
    expect(save().equipped, isNot(contains('snow_boots')));
    expect(p().toggleEquipped(ItemCatalog.byId('ice_guard')!), isTrue);
  });

  test('daily gift: once a day, and missing days loses nothing', () {
    expect(p().claimDaily(), isTrue);
    expect(p().claimDaily(), isFalse);
    now = DateTime(2027, 1, 9);
    expect(p().claimDaily(), isTrue);
    expect(save().dailyIndex, 2);
  });

  test('missions follow real battles, pay once and reset daily', () {
    p().recordBattle(win('w1_l01', hits: 9));
    p().recordBattle(win('w1_l02', id: 'b', hits: 9));
    final done = p().todaysMissions.where((m) => p().missionProgress(m) >= m.goal).toList();
    expect(done, isNotEmpty);
    expect(p().claimMission(done.first), isTrue);
    expect(p().claimMission(done.first), isFalse);
    now = now.add(const Duration(days: 1));
    for (final m in p().todaysMissions) {
      expect(p().missionProgress(m), 0);
      expect(p().isMissionClaimed(m), isFalse);
    }
  });

  test('achievements unlock once and champions count once', () {
    expect(p().recordBattle(win('w1_boss'))!.newAchievements.map((a) => a.id), contains('first_snowball'));
    expect(p().recordBattle(win('w1_boss', id: 'b'))!.newAchievements, isEmpty);
    expect(save().counters['champions'], 1);
  });

  test('version 1 saves migrate; odd values are tolerated', () {
    final s = SaveData.fromJson({'version': 1, 'coins': 77, 'completedLevels': ['w1_l01'], 'inventory': {'gone': 3, 'ice_guard': 2}, 'counters': 'broken'});
    expect(s.coins, 77);
    expect(s.levelStars, {'w1_l01': 1});
    expect(s.inventory, {'ice_guard': 2});
    expect(s.counters, isEmpty);
  });

  test('wrongly typed fields fall back without losing the rest', () {
    final s = SaveData.fromJson({'version': 'two', 'coins': 'many', 'playerName': 7, 'tutorialDone': 'yes', 'dailyIndex': true, 'levelStars': {'w1_l01': 3}});
    expect(s.levelStars, {'w1_l01': 3});
    expect(s.coins, SaveData.startingCoins);
    expect(s.playerName, 'Snow Star');
  });

  test('a full disk never stops the game, and saving recovers', () async {
    final broken = _FlakyStore();
    final c = ProviderContainer(overrides: [
      campaignProvider.overrideWithValue(loadCampaign()),
      saveStoreProvider.overrideWithValue(broken),
    ]);
    addTearDown(c.dispose);
    final p = c.read(progressProvider.notifier)..setHero('moss');
    await p.flush();
    expect(c.read(progressProvider).heroId, 'moss');
    broken.full = false;
    p.setName('Icy');
    await p.flush();
    expect(broken.data!['heroId'], 'moss');
  });

  test('disk store survives a reopen and a damaged record', () async {
    final dir = await Directory.systemTemp.createTemp('snowball');
    var disk = await HiveSaveStore.open(dir.path);
    await disk.write({'coins': 1});
    await disk.write({'coins': 2});
    await Hive.close();
    disk = await HiveSaveStore.open(dir.path);
    expect(disk.read(), {'coins': 2});
    await Hive.box<String>(HiveSaveStore.boxName).put('main', '{broken');
    expect(disk.read(), {'coins': 1});
    await Hive.close();
    await dir.delete(recursive: true);
  });
}
