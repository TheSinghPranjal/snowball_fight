import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/palette.dart';
import '../../../../app/widgets/fighter_view.dart';
import '../../../../app/widgets/sketch_box.dart';
import '../../../../app/widgets/story_background.dart';
import '../../../../core/audio/game_audio.dart';
import '../../../profile/progress_controller.dart';
import '../../domain/entities/battle_result.dart';
import '../../domain/entities/game_item.dart';
import '../../domain/entities/level_config.dart';
import '../../domain/entities/special_attack.dart';
import '../../game/animation/fighter_anim.dart';
import '../../game/battle_setup.dart';
import '../../game/snowball_game.dart';
import '../widgets/battle_hud.dart';
import '../widgets/pause_menu.dart';
import '../widgets/result_panel.dart';

/// Hosts one battle at a time: the Flame game, its HUD and its menus.
class BattleScreen extends ConsumerStatefulWidget {
  const BattleScreen({super.key, required this.levelId});

  final String levelId;

  @override
  ConsumerState<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends ConsumerState<BattleScreen> {
  late final LevelConfig? _level = ref.read(campaignProvider).levelById(widget.levelId);
  SnowballGame? _game;
  bool _paused = false;
  BattleResult? _result;
  BattleRewards? _rewards;

  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onInactive: _pause,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    final level = _level;
    if (level == null || !_mayPlay(level)) {
      // A stale link or a locked level: go somewhere sensible instead.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(Routes.map);
      });
      return;
    }
    ref.read(audioProvider).playMusic(
      level.isChampion ? Music.boss : Music.values.byName(level.regionId),
    );
    _game = _createGame(level);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decoded while the battle loads, so no control ever appears blank.
    for (final icon in [
      for (final n in const ['arrow', 'dodge', 'aim', 'throw', 'pause', 'heart', 'lock', 'star', 'star_empty', 'coin', 'map', 'retry', 'play'])
        'ui/$n',
      for (final s in SpecialAttackType.values) 'ui/${s.name}',
      for (final id in ref.read(progressProvider).equipped) 'items/$id',
    ]) {
      unawaited(precacheImage(AssetImage('assets/images/$icon.webp'), context));
    }
  }

  bool _mayPlay(LevelConfig level) => ref
      .read(campaignProvider)
      .isUnlocked(level, ref.read(progressProvider).completedLevels);

  SnowballGame _createGame(LevelConfig level) {
    final save = ref.read(progressProvider);
    final progress = ref.read(progressProvider.notifier);
    final settings = ref.read(settingsProvider);
    return SnowballGame(
      setup: BattleSetup(
        sessionId: '${DateTime.now().microsecondsSinceEpoch}',
        level: level,
        archetypes: ref.read(campaignProvider).archetypes,
        heroId: save.heroId,
        difficulty: settings.difficulty,
        unlockedSpecials: progress.unlockedSpecials,
        loadout: [
          for (final id in save.equipped)
            if (ItemCatalog.byId(id) case final item?)
              (item: item, quantity: save.quantityOf(id)),
        ],
        simpleThrow: settings.simpleThrow,
        dodgeHelper: settings.dodgeHelper,
        tutorial: level.tutorial && !save.tutorialDone,
      ),
      callbacks: BattleCallbacks(
        audio: ref.read(audioProvider),
        // Rewards are saved the moment the battle is decided. Closing the app
        // during the celebration loses nothing, and nothing is paid twice.
        onDecided: (r) => _rewards = progress.recordBattle(r),
        onEnded: _showResult,
        onItemUsed: progress.consume,
        onHaptic: (kind) {
          if (!ref.read(settingsProvider).vibration) return;
          unawaited(switch (kind) {
            HapticKind.light => HapticFeedback.lightImpact(),
            HapticKind.medium => HapticFeedback.mediumImpact(),
          });
        },
      ),
    );
  }

  void _showResult(BattleResult result) {
    if (!mounted) return;
    _game?.pauseEngine();
    if (_rewards?.newAchievements.isNotEmpty ?? false) {
      ref.read(audioProvider).play(Sfx.achievement);
    }
    setState(() => _result = result);
  }

  void _pause() {
    if (_paused || _result != null || _game == null || !mounted) return;
    _game!
      ..setMove(0)
      ..pauseEngine();
    setState(() => _paused = true);
  }

  void _resume() {
    setState(() => _paused = false);
    _game!.resumeEngine();
  }

  void _restart() => setState(() {
    _paused = false;
    _result = null;
    _rewards = null;
    _game = _createGame(_level!);
  });

  void _leave() => context.go(Routes.region(_level!.regionId));

  void _next(LevelConfig next) => context.pushReplacement(Routes.battle(next.id));

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) return const Scaffold();
    final campaign = ref.watch(campaignProvider);
    final result = _result;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (result != null) {
          _leave();
        } else {
          _paused ? _resume() : _pause();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget(
              // A new game instance gets a new widget and a clean loop.
              key: ObjectKey(game),
              game: game,
              loadingBuilder: (_) => _Loading(level: _level!, hero: game.setup.heroId),
              errorBuilder: (_, _) => _LoadProblem(onBack: _leave),
            ),
            if (result == null)
              BattleHud(key: ValueKey(game.setup.sessionId), game: game, onPause: _pause),
            if (_paused) PauseMenu(onResume: _resume, onRestart: _restart, onLeave: _leave),
            if (result != null)
              ResultPanel(
                result: result,
                rewards: _rewards,
                level: _level!,
                heroId: game.setup.heroId,
                next: campaign.nextAfter(_level.id),
                onNext: _next,
                onRetry: _restart,
                onMap: _leave,
              ),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.level, required this.hero});

  final LevelConfig level;
  final String hero;

  @override
  Widget build(BuildContext context) => StoryBackground(
    region: level.background,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FighterView(id: hero, anims: const [FighterAnim.walk], size: 140),
          SketchBox(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: SketchText(level.name, style: AppText.title),
          ),
        ],
      ),
    ),
  );
}

class _LoadProblem extends StatelessWidget {
  const _LoadProblem({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: GestureDetector(
      onTap: onBack,
      child: const SketchBox(
        padding: EdgeInsets.all(22),
        child: SketchText('Oops, the snow melted! Tap to go back.', style: AppText.button),
      ),
    ),
  );
}
