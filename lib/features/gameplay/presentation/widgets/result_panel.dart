import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/palette.dart';
import '../../../../app/widgets/fighter_view.dart';
import '../../../../app/widgets/game_icon.dart';
import '../../../../app/widgets/sketch_box.dart';
import '../../../../app/widgets/sketch_button.dart';
import '../../../../core/audio/game_audio.dart';
import '../../../profile/progress_controller.dart';
import '../../domain/entities/battle_result.dart';
import '../../domain/entities/level_config.dart';
import '../../game/animation/fighter_anim.dart';

/// Victory and defeat. Only displays rewards; they are already saved.
class ResultPanel extends StatelessWidget {
  const ResultPanel({
    super.key,
    required this.result,
    required this.rewards,
    required this.level,
    required this.heroId,
    required this.next,
    required this.onNext,
    required this.onRetry,
    required this.onMap,
  });

  final BattleResult result;
  final BattleRewards? rewards;
  final LevelConfig level;
  final String heroId;
  final LevelConfig? next;
  final ValueChanged<LevelConfig> onNext;
  final VoidCallback onRetry;
  final VoidCallback onMap;

  static const _encouragement = [
    'So close! You are getting better every time.',
    'Great try! Dodge when you see the red spot.',
    'Brrr, what a battle! Ready for another go?',
  ];

  String get _title => !result.won
      ? 'Good try!'
      : level.isChampion
      ? (next == null ? 'You are the Winter Champion!' : 'Champion beaten!')
      : 'You win!';

  @override
  Widget build(BuildContext context) {
    final r = rewards;
    return ColoredBox(
      color: Palette.ink.withValues(alpha: 0.35),
      child: SafeArea(
        minimum: const EdgeInsets.all(10),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 620,
              child: SketchBox(
                radius: 30,
                padding: const EdgeInsets.fromLTRB(14, 14, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  children: [
                    Row(
                      children: [
                        FighterView(id: heroId, size: 178, anims: [result.won ? FighterAnim.celebrate : FighterAnim.idle]),
                        Expanded(
                          child: Column(
                            spacing: 8,
                            children: [
                              FittedBox(child: SketchText(_title, style: AppText.title.copyWith(fontSize: 32))),
                              if (result.won) ...[
                                _StarShow(stars: result.stars),
                                _Stats(result: result, coins: r?.coins.total ?? 0),
                              ] else
                                SketchText(
                                  _encouragement[result.stats.throws % _encouragement.length],
                                  style: AppText.body.copyWith(fontSize: 21),
                                  textAlign: TextAlign.center,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (r?.unlockedSpecial case final special?)
                      _Banner(icon: 'ui/${special.name}', text: 'New magic: ${special.label}! ${special.description}'),
                    for (final a in (r?.newAchievements ?? const []).take(2))
                      _Banner(icon: 'ui/trophy', text: 'New badge: ${a.title}! +${a.reward} coins'),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 12,
                      children: [
                        SketchButton(label: 'Levels', icon: 'ui/map', color: Palette.lavender, onPressed: onMap),
                        SketchButton(
                          label: result.won ? 'Play again' : 'Try again',
                          icon: 'ui/retry',
                          color: result.won ? Palette.icyBlue : Palette.mint,
                          fontSize: result.won ? 18 : 22,
                          onPressed: onRetry,
                        ),
                        if (result.won && next != null)
                          SketchButton(label: 'Next', icon: 'ui/play', fontSize: 24, color: Palette.coral, onPressed: () => onNext(next!)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) => SketchBox(
    color: Palette.sunshine,
    shadow: false,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        GameIcon(icon, size: 34),
        Flexible(child: SketchText(text, style: AppText.body)),
      ],
    ),
  );
}

class _Stats extends StatelessWidget {
  const _Stats({required this.result, required this.coins});

  final BattleResult result;
  final int coins;

  @override
  Widget build(BuildContext context) {
    Widget stat(String icon, String value, String label) => Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [GameIcon(icon, size: 30), SketchText(value, style: AppText.title.copyWith(fontSize: 22))],
        ),
        SketchText(label, style: AppText.small),
      ],
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        TweenAnimationBuilder(
          tween: IntTween(begin: 0, end: coins),
          duration: const Duration(milliseconds: 1300),
          builder: (_, v, _) => stat('ui/coin', '+$v', 'Coins'),
        ),
        stat('ui/heart', '${(result.healthFraction * 100).round()}%', 'Health left'),
        stat('ui/aim', '${(result.stats.accuracy * 100).round()}%', 'Good throws'),
      ],
    );
  }
}

/// Stars pop in one at a time, each with a chime.
class _StarShow extends ConsumerStatefulWidget {
  const _StarShow({required this.stars});

  final int stars;

  @override
  ConsumerState<_StarShow> createState() => _StarShowState();
}

class _StarShowState extends ConsumerState<_StarShow> {
  int _shown = 0;
  late final Timer _timer = Timer.periodic(const Duration(milliseconds: 380), (t) {
    if (_shown >= widget.stars) return t.cancel();
    ref.read(audioProvider).play(Sfx.coin);
    setState(() => _shown++);
  });

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${widget.stars} of 3 stars',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          Stack(
            children: [
              const GameIcon('ui/star_empty', size: 62),
              AnimatedScale(
                scale: i < _shown ? 1 : 0,
                duration: const Duration(milliseconds: 420),
                curve: Curves.elasticOut,
                child: const GameIcon('ui/star', size: 62),
              ),
            ],
          ),
      ],
    ),
  );
}
