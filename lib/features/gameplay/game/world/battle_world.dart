import 'dart:math' as math;

import 'package:flame/components.dart';

import '../../../../app/constants/game_constants.dart';
import '../../../../core/audio/game_audio.dart';
import '../../domain/entities/battle_result.dart';
import '../../domain/entities/game_item.dart';
import '../../domain/entities/level_config.dart';
import '../../domain/entities/special_attack.dart';
import '../../domain/systems/enemy_brain.dart';
import '../../domain/systems/mana_system.dart';
import '../../domain/systems/reward_system.dart';
import '../animation/fighter_anim.dart';
import '../battle_setup.dart';
import '../components/effects/aim_guide.dart';
import '../components/effects/ground_markers.dart';
import '../components/effects/offscreen_hints.dart';
import '../components/effects/particle_field.dart';
import '../components/environment/obstacle.dart';
import '../components/fighters/enemy.dart';
import '../components/fighters/player.dart';
import '../components/specials/special_attack_component.dart';
import '../game_assets.dart';
import '../hud_state.dart';
import '../systems/combat_system.dart';
import '../systems/enemy_ai_system.dart';
import '../systems/inventory_system.dart';
import '../systems/movement_system.dart';
import '../systems/projectile_system.dart';
import '../systems/tutorial_system.dart';
import 'atmosphere.dart';
import 'scenery.dart';
import 'scenery_layout.dart';

/// One battle: builds the level and runs the systems in a fixed order.
class BattleWorld extends World {
  BattleWorld(this.setup, this.callbacks) : _random = math.Random(setup.seed);

  static const double introSeconds = 1.6;
  static const double outroSeconds = 2.2;

  final BattleSetup setup;
  final BattleCallbacks callbacks;
  final math.Random _random;

  late final Player player;
  final List<Enemy> enemies = [];
  final List<Obstacle> obstacles = [];

  late final MovementSystem movement = MovementSystem(obstacles);
  late final ProjectileSystem projectiles = ProjectileSystem(add);
  late final CombatSystem combat = CombatSystem(this, callbacks, _random);
  late final EnemyAiSystem _ai = EnemyAiSystem(this);
  late final ManaSystem mana = ManaSystem(unlocked: setup.unlockedSpecials);
  late final InventorySystem inventory = InventorySystem(
    setup.loadout,
    setup.level.allowedItems,
  );
  late final TutorialSystem tutorial = TutorialSystem(
    enabled: setup.tutorial,
    simpleThrow: setup.simpleThrow,
  );
  late final ParticleField particles = ParticleField(_random);
  final AimGuide aimGuide = AimGuide();

  BattlePhase phase = BattlePhase.intro;
  double _phaseTime = 0;
  bool _endReported = false;
  BattleResult? result;

  final double playerMinX = 55;
  late final double playerMaxX;

  bool get isPlaying => phase == BattlePhase.playing;
  Iterable<Enemy> get activeEnemies => enemies.where((e) => !e.isDefeated);

  @override
  Future<void> onLoad() async {
    final level = setup.level;
    _addScenery(level.background);
    for (final o in level.objects) {
      _addObstacle(Obstacle(type: o.type, x: o.x));
    }
    player = Player(
      heroId: setup.heroId,
      position: Vector2(level.playerStartX, GameConstants.groundY),
    );
    _addEnemies(level);
    playerMaxX =
        enemies.map((e) => e.minX - e.halfWidth).reduce(math.min) - 10;
    addAll([player, GroundMarkers(), aimGuide, particles, OffscreenHints()]);
    projectiles.prewarm();
  }

  void _addObstacle(Obstacle o) {
    obstacles.add(o);
    add(o);
  }

  void _addScenery(String region) {
    final mid = ParallaxLayer(
      asset: GameAssets.mid(region),
      depth: 0.3,
      top: SceneryLayout.midTop,
      height: SceneryLayout.midHeight,
      priority: -8,
    );
    final far = ParallaxLayer(
      asset: GameAssets.far(region),
      depth: 0.65,
      top: SceneryLayout.farTop,
      height: SceneryLayout.farHeight,
      priority: -10,
    );
    final width = setup.level.worldWidth;
    addAll([
      far,
      if (region == 'bay') Water.lagoon(region, far, mid),
      mid,
      MistAndSpray(region, mid),
      WindowGlow(region, mid),
      ParallaxLayer(
        asset: GameAssets.ground(region),
        depth: 0,
        top: SceneryLayout.groundTop,
        height: SceneryLayout.groundHeight,
        priority: -6,
      ),
      Water.nearShore(region, far, mid),
      for (final (i, x) in [90.0, 420.0, 930.0, width - 420, width - 60].indexed)
        ShoreRock(
          x: x,
          asset: GameAssets.rocks[region == 'bay' ? i % 2 : 0],
          scale: 0.7 + (i * 2 % 3) * 0.22,
        ),
      SunHaze(),
      for (final x in [165.0, 960.0, width - 190]) Lantern(x),
      SwayingTree(region: region, x: 40, scale: 1.05),
      SwayingTree(region: region, x: 830, scale: 0.8),
      SwayingTree(region: region, x: width - 30, scale: 1.1),
    ]);
  }

  /// Gives each enemy its own stretch of snow so team-mates never overlap.
  void _addEnemies(LevelConfig level) {
    final placed = [...level.enemies]..sort((a, b) => a.x.compareTo(b.x));
    for (var i = 0; i < placed.length; i++) {
      final p = placed[i];
      final a = setup.archetypes[p.type]!;
      final half = GameConstants.bodyWidth * a.scale / 2;
      final reach = p.elevation > 0 ? 115 - half : (a.isBoss ? 230.0 : 130.0);
      var minX = math.max(p.x - reach, 840 + half);
      var maxX = math.min(p.x + reach, level.worldWidth - half - 20);
      if (i > 0) {
        minX = math.max(minX, (placed[i - 1].x + p.x) / 2 + half + 6);
      }
      if (i + 1 < placed.length) {
        maxX = math.min(maxX, (placed[i + 1].x + p.x) / 2 - half - 6);
      }
      // Never inside scenery, where no snowball could reach them.
      if (p.elevation == 0) {
        for (final o in obstacles) {
          if (o.x > p.x) maxX = math.min(maxX, o.left - half - 4);
          if (o.x < p.x) minX = math.max(minX, o.right + half + 4);
        }
      }
      if (p.elevation > 0) {
        _addObstacle(
          Obstacle(type: ObstacleType.platform, x: p.x, height: p.elevation),
        );
      }
      final enemy = Enemy(
        archetype: a,
        brain: EnemyBrain(
          archetype: a,
          random: math.Random(_random.nextInt(1 << 31)),
          reactionScale:
              level.enemyReactionScale * setup.difficulty.enemyReaction,
          accuracyScale: level.enemyAccuracyScale,
          throwSpeedScale: level.enemyThrowSpeedScale,
        ),
        minX: math.min(minX, p.x),
        maxX: math.max(maxX, p.x),
        healthScale: level.enemyHealthScale,
        x: p.x,
        elevation: p.elevation,
      );
      enemies.add(enemy);
      add(enemy);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _phaseTime += dt;
    switch (phase) {
      case BattlePhase.intro:
        if (_phaseTime >= introSeconds) _enter(BattlePhase.playing);
      case BattlePhase.playing:
        mana.update(dt);
        inventory.update(dt);
        if (tutorial.enemiesMayAct) _ai.update(dt);
      case BattlePhase.won:
      case BattlePhase.lost:
        if (_phaseTime >= outroSeconds && !_endReported) {
          _endReported = true;
          callbacks.onEnded?.call(result!);
        }
    }
  }

  void _enter(BattlePhase next) {
    phase = next;
    _phaseTime = 0;
  }

  // ---- Player actions that touch several systems ---------------------------

  bool useItem(String id) {
    if (!isPlaying || player.isDefeated) return false;
    final item = inventory.use(id, player);
    if (item == null) return false;
    if (item.shop == ItemShop.defensive) stats.defensiveItemsUsed++;
    callbacks.onItemUsed?.call(id);
    callbacks.audio.play(Sfx.shield, volume: 0.7);
    particles.puff(player.x, player.y - 70, count: 14, colourful: true);
    return true;
  }

  bool castSpecial(SpecialAttackType type) {
    if (!isPlaying || player.isDefeated || !mana.trySpend(type)) return false;
    player
      ..cancelAim()
      ..playOnce(FighterAnim.special);
    stats.specialsUsed.update(type.name, (v) => v + 1, ifAbsent: () => 1);
    add(SpecialAttackComponent.of(type));
    return true;
  }

  BattleStats get stats => combat.stats;

  // ---- Endings -------------------------------------------------------------

  void checkVictory() {
    final won = switch (setup.level.victory) {
      VictoryCondition.defeatAll => activeEnemies.isEmpty,
      VictoryCondition.defeatChampion =>
        !activeEnemies.any((e) => e.archetype.isBoss),
    };
    if (won) _end(won: true);
  }

  void lose() => _end(won: false);

  void _end({required bool won}) {
    if (!isPlaying) return;
    projectiles.retireAll();
    player.cancelAim();
    if (won) {
      for (final e in activeEnemies) {
        e.knockOut();
      }
      player
        ..baseAnim = FighterAnim.celebrate
        ..playOnce(FighterAnim.celebrate);
    } else {
      for (final e in enemies) {
        e.brain.celebrate();
      }
    }
    _enter(won ? BattlePhase.won : BattlePhase.lost);
    result = BattleResult(
      sessionId: setup.sessionId,
      levelId: setup.level.id,
      won: won,
      healthFraction: player.healthFraction,
      stats: stats,
      stars: RewardSystem.stars(
        won: won,
        healthFraction: player.healthFraction,
        accuracy: stats.accuracy,
        criteria: setup.level.stars,
      ),
    );
    callbacks.audio.play(won ? Sfx.victory : Sfx.defeat);
    callbacks.onDecided?.call(result!);
  }
}
