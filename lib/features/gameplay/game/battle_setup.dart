import '../../../core/audio/game_audio.dart';
import '../domain/entities/battle_result.dart';
import '../domain/entities/difficulty.dart';
import '../domain/entities/enemy_archetype.dart';
import '../domain/entities/game_item.dart';
import '../domain/entities/level_config.dart';
import '../domain/entities/special_attack.dart';

/// Everything a battle needs to start. Immutable, so Retry can reuse it.
class BattleSetup {
  const BattleSetup({
    required this.sessionId,
    required this.level,
    required this.archetypes,
    required this.heroId,
    required this.difficulty,
    required this.unlockedSpecials,
    required this.loadout,
    this.simpleThrow = false,
    this.dodgeHelper = true,
    this.tutorial = false,
    this.seed,
  });

  final String sessionId;
  final LevelConfig level;
  final Map<String, EnemyArchetype> archetypes;
  final String heroId;
  final GameDifficulty difficulty;
  final Set<SpecialAttackType> unlockedSpecials;

  /// Equipped items and how many are owned, in tray order.
  final List<({GameItem item, int quantity})> loadout;
  final bool simpleThrow;
  final bool dodgeHelper;
  final bool tutorial;

  /// Fixes all randomness, for tests.
  final int? seed;
}

enum HapticKind { light, medium }

/// How the battle talks to the rest of the app.
class BattleCallbacks {
  const BattleCallbacks({
    required this.audio,
    this.onDecided,
    this.onEnded,
    this.onItemUsed,
    this.onHaptic,
  });

  final GameAudio audio;

  /// Fired the instant the battle is won or lost, so progress is saved first.
  final void Function(BattleResult result)? onDecided;

  /// Fired after the victory or defeat animation has played.
  final void Function(BattleResult result)? onEnded;
  final void Function(String itemId)? onItemUsed;
  final void Function(HapticKind kind)? onHaptic;
}
