import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/core/audio/game_audio.dart';
import 'package:snowball_fight/data/repositories/campaign_repository.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/battle_result.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/difficulty.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/game_item.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/level_config.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/special_attack.dart';
import 'package:snowball_fight/features/gameplay/domain/systems/ballistics.dart';
import 'package:snowball_fight/features/gameplay/game/battle_setup.dart';
import 'package:snowball_fight/features/gameplay/game/components/projectiles/snowball.dart';
import 'package:snowball_fight/features/gameplay/game/game_assets.dart';
import 'package:snowball_fight/features/gameplay/game/snowball_game.dart';

Campaign loadCampaign() => CampaignRepository.parse(
  File('assets/config/campaign.json').readAsStringSync(),
);

Future<ui.Image> _pixel() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawPaint(ui.Paint());
  return recorder.endRecording().toImage(1, 1);
}

/// Runs the real game without a window, stepping time by hand.
class BattleHarness {
  BattleHarness._(this.game, this.audio);

  final SnowballGame game;
  final SilentAudio audio;
  final List<BattleResult> decided = [];
  final List<BattleResult> ended = [];
  final List<String> used = [];

  /// Simulated seconds so far.
  double elapsed = 0;

  static Future<BattleHarness> start(
    LevelConfig level, {
    Campaign? campaign,
    GameDifficulty difficulty = GameDifficulty.normal,
    Set<SpecialAttackType> specials = const {},
    Map<String, int> items = const {},
    bool tutorial = false,
    bool simpleThrow = false,
    int seed = 1,
    bool skipIntro = true,
  }) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final archetypes = (campaign ?? loadCampaign()).archetypes;
    final audio = SilentAudio();
    late final BattleHarness h;
    final game = SnowballGame(
      setup: BattleSetup(
        sessionId: 'test-$seed',
        level: level,
        archetypes: archetypes,
        heroId: 'pip',
        difficulty: difficulty,
        unlockedSpecials: specials,
        loadout: [
          for (final e in items.entries)
            (item: ItemCatalog.byId(e.key)!, quantity: e.value),
        ],
        tutorial: tutorial,
        simpleThrow: simpleThrow,
        seed: seed,
      ),
      callbacks: BattleCallbacks(
        audio: audio,
        onDecided: (r) => h.decided.add(r),
        onEnded: (r) => h.ended.add(r),
        onItemUsed: (id) => h.used.add(id),
      ),
    );
    h = BattleHarness._(game, audio);
    for (final path in GameAssets.forBattle(level, 'pip', archetypes)) {
      game.images.add(path, await _pixel());
    }
    game.onGameResize(Vector2(1560, 720));
    // ignore: invalid_use_of_internal_member
    await game.load();
    // ignore: invalid_use_of_internal_member
    game.mount();
    for (var i = 0; i < 5; i++) {
      game.update(1 / 60);
      await Future<void>.delayed(Duration.zero);
    }
    await game.ready();
    if (skipIntro) h.run(1.7);
    return h;
  }

  void run(double seconds, {double dt = 1 / 60}) {
    for (var t = 0.0; t < seconds; t += dt) {
      game.update(dt);
    }
  }

  /// Steps until [done] or [limit] seconds pass. Returns whether it finished.
  bool runUntil(bool Function() done, {double limit = 10}) {
    for (var t = 0.0; t < limit; t += 1 / 60) {
      if (done()) return true;
      game.update(1 / 60);
      elapsed += 1 / 60;
    }
    return done();
  }

  /// Aims exactly at [x] on the ground through the public input surface.
  void throwAtX(double x, {double height = 60}) {
    final p = game.battle.player;
    game.beginAim();
    final aim = Ballistics.comfortableThrow(p.handPosition, (x: x, y: p.y - height));
    p
      ..aimAngle = aim.angle
      ..aimPower = aim.power;
    game.throwSnowball();
  }

  void dispose() => game.onRemove();
}

/// A stand-in for a casual child: imprecise aim, slow reactions, and it only
/// dodges some of the snowballs it sees coming.
class ChildBot {
  ChildBot(this.h, int seed, {this.aimError = 65, this.dodgeSkill = 0.55})
    : _r = math.Random(seed);

  final BattleHarness h;
  final double aimError;
  final double dodgeSkill;
  final math.Random _r;
  double _think = 1;
  final Set<int> _seen = {};

  void step(double dt) {
    final b = h.game.battle;
    if (!b.isPlaying) return;
    for (final Snowball s in b.projectiles.pool) {
      if (!s.live || s.team != Team.enemy) continue;
      final close = (s.landingX - b.player.x).abs() < 80;
      if (!close || s.timeToLanding > 0.4 || !_seen.add(s.id)) continue;
      if (_r.nextDouble() < dodgeSkill) {
        h.game.dodge(b.player.x > 300 ? -1 : 1);
      }
    }
    _think -= dt;
    if (_think > 0) return;
    _think = 1.5 + _r.nextDouble() * 0.9;
    for (final s in SpecialAttackType.values.reversed) {
      if (h.game.castSpecial(s)) return;
    }
    final foes = b.activeEnemies.toList();
    if (foes.isEmpty || !b.player.canThrow) return;
    final e = foes[_r.nextInt(foes.length)];
    final miss = (_r.nextDouble() + _r.nextDouble() - 1) * aimError * 1.6;
    h.throwAtX(e.x + miss, height: (540 - e.y) + e.height * 0.5);
  }
}
