import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../../../app/constants/game_constants.dart';
import '../domain/entities/special_attack.dart';
import '../domain/systems/ballistics.dart';
import 'battle_setup.dart';
import 'game_assets.dart';
import 'hud_state.dart';
import 'world/battle_world.dart';
import 'world/camera_rig.dart';
import 'world/scenery.dart';

/// Engine shell: loading, fixed timestep, camera and the input surface that
/// the Flutter HUD calls. Battle rules live in [BattleWorld] and its systems.
class SnowballGame extends FlameGame<BattleWorld> with HasCollisionDetection {
  SnowballGame({required this.setup, required this.callbacks})
    : super(world: BattleWorld(setup, callbacks)) {
    // The battle screen pauses explicitly and shows its pause menu instead.
    pauseWhenBackgrounded = false;
    // Flame shares one global cache by default. Retry overlaps two battles for
    // a moment, so the old one must not clear the new one's pictures.
    images = Images();
  }

  final BattleSetup setup;
  final BattleCallbacks callbacks;
  final ValueNotifier<HudState> hud = ValueNotifier(const HudState());
  late final CameraRig _rig = CameraRig(this);

  double _accumulator = 0;

  BattleWorld get battle => world;

  @override
  Color backgroundColor() => const Color(0xFFB9E7FA);

  @override
  Future<void> onLoad() async {
    await images.loadAll(
      GameAssets.forBattle(setup.level, setup.heroId, setup.archetypes),
    );
    camera.backdrop.add(SkyBackdrop(setup.level.background));
    camera.viewport.add(Snowfall(math.Random(setup.seed)));
    _rig.fit();
    await add(_rig);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _rig.fit();
  }

  /// Steps the simulation at a constant rate. Slow frames run several small
  /// steps, so snowballs never tunnel and arcs match on every device.
  @override
  void update(double dt) {
    const step = GameConstants.fixedStep;
    _accumulator = math.min(
      _accumulator + dt,
      step * GameConstants.maxStepsPerFrame,
    );
    // The epsilon keeps exact 1/60 frames from slipping by rounding.
    while (_accumulator >= step - 1e-6) {
      _accumulator -= step;
      super.update(step);
    }
    if (isLoaded && battle.isLoaded) _publishHud();
  }

  void _publishHud() {
    final p = battle.player;
    // ValueNotifier skips listeners when the rounded state is unchanged.
    hud.value = HudState(
      phase: battle.phase,
      playerHealth: HudState.round(p.healthFraction, 100),
      enemies: [
        for (final e in battle.activeEnemies)
          HudEnemy(
            e.archetype.name,
            HudState.round(e.healthFraction, 100),
            isBoss: e.archetype.isBoss,
          ),
      ],
      enemiesTotal: battle.enemies.length,
      mana: (battle.mana.mana * 20 + 1e-6).floor() / 20,
      specialCooldown: HudState.round(
        battle.mana.cooldown / SpecialAttackTuning.cooldownSeconds,
        20,
      ),
      dodgeCooldown: HudState.round(
        p.dodgeCooldown / GameConstants.dodgeCooldown,
        20,
      ),
      aiming: p.aiming,
      aimPower: p.aiming
          ? HudState.round(
              (p.aimPower - GameConstants.minThrowPower) /
                  (GameConstants.maxThrowPower - GameConstants.minThrowPower),
              40,
            )
          : 0,
      aimAngle: p.aiming
          ? HudState.round(
              (p.aimAngle - GameConstants.minThrowAngle) /
                  (GameConstants.maxThrowAngle - GameConstants.minThrowAngle),
              40,
            )
          : 0,
      hopDirection: battle.isPlaying ? p.hopDirection : 0,
      canThrow: p.canThrow,
      items: battle.inventory.hud,
      chilled: p.isChilled,
      tutorial: battle.tutorial.step,
    );
  }

  // ---- Input from the HUD --------------------------------------------------

  bool get _ready => isLoaded && battle.isLoaded && battle.isPlaying && !paused;

  void setMove(int direction) {
    if (!isLoaded || !battle.isLoaded) return;
    battle.player.setMove(direction);
    if (direction != 0 && battle.isPlaying) battle.tutorial.onMove();
  }

  void dodge(int direction) {
    if (_ready && battle.player.dodge(direction)) battle.tutorial.onDodge();
  }

  void beginAim() {
    if (_ready && battle.player.beginAim()) battle.tutorial.onAim();
  }

  void cancelAim() {
    if (_ready) battle.player.cancelAim();
  }

  void adjustAim(double dx, double dy) {
    if (!_ready || !battle.player.aiming) return;
    battle.player.adjustAim(dx, dy);
    battle.tutorial.onAdjust(dx.abs() + dy.abs());
  }

  /// Held + and - buttons. Each press moves at least one visible step, so
  /// quick taps give fine control.
  void holdPower(int direction) {
    if (isLoaded && battle.isLoaded) battle.player.powerInput = direction;
    if (direction != 0) _nudge(direction * 14.0, 0);
  }

  void holdAngle(int direction) {
    if (isLoaded && battle.isLoaded) battle.player.angleInput = direction;
    if (direction != 0) _nudge(0, direction * 1.0);
  }

  void _nudge(double power, double degrees) {
    if (!_ready || !battle.player.aiming) return;
    battle.player.nudgeAim(power, degrees);
    battle.tutorial.onAdjust(21);
  }

  void throwSnowball() {
    if (_ready && battle.player.aiming) battle.player.releaseThrow();
  }

  /// Simple mode: throws at a tapped screen point, helping towards opponents.
  void throwAt(Offset screen) {
    if (!_ready) return;
    final tap = camera.globalToLocal(Vector2(screen.dx, screen.dy));
    Vec target = (x: tap.x, y: math.min(tap.y, GameConstants.groundY));
    for (final e in battle.activeEnemies) {
      if ((e.x - tap.x).abs() < e.halfWidth + 70) {
        target = (x: e.x, y: e.y - e.height * 0.5);
      }
    }
    final p = battle.player;
    if (target.x < p.x + 120) return;
    final aim = Ballistics.comfortableThrow(p.handPosition, target);
    p
      ..aimAngle = aim.angle
      ..aimPower = aim.power;
    if (p.releaseThrow()) battle.tutorial.onAdjust(100);
  }

  /// Simple mode for the big button: throws at the nearest opponent.
  void throwAtNearest() {
    if (!_ready || battle.activeEnemies.isEmpty) return;
    final e = battle.activeEnemies.reduce((a, b) => a.x < b.x ? a : b);
    final at = camera.localToGlobal(Vector2(e.x, e.y - e.height * 0.5));
    throwAt(Offset(at.x, at.y));
  }

  bool useItem(String id) => _ready && battle.useItem(id);

  bool castSpecial(SpecialAttackType type) =>
      _ready && battle.castSpecial(type);

  void skipTutorial() {
    if (isLoaded && battle.isLoaded) battle.tutorial.skip();
  }

  @override
  void onRemove() {
    images.clearCache();
    super.onRemove();
  }
}
