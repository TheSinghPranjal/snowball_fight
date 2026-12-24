import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/sketch_button.dart';
import '../../app/widgets/story_page.dart';
import '../gameplay/domain/entities/level_config.dart';

class LevelSelectScreen extends ConsumerWidget {
  const LevelSelectScreen({super.key, required this.regionId});

  final String regionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaign = ref.watch(campaignProvider);
    final save = ref.watch(progressProvider);
    final region = campaign.regions.firstWhere(
      (r) => r.id == regionId,
      orElse: () => campaign.regions.first,
    );
    final done = save.completedLevels;
    final current = campaign.levels.where((l) => !done.contains(l.id)).firstOrNull;
    return StoryPage(
      title: region.name,
      region: region.background,
      backTo: Routes.map,
      actions: [
        SketchButton(
          icon: 'ui/bag',
          semanticLabel: 'My bag',
          color: Palette.lavender,
          padding: const EdgeInsets.all(8),
          onPressed: () => context.push(Routes.inventory),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, box) {
          // Two rows of a winding trail, with the champion at the end.
          final size = ((box.maxHeight - 60) / 2).clamp(84.0, 138.0);
          final gap = ((box.maxWidth - size * 6) / 5).clamp(6.0, 34.0);
          Widget row(Iterable<LevelConfig> levels) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: gap,
            children: [
              for (final l in levels)
                _LevelNode(
                  level: l,
                  size: size,
                  stars: save.levelStars[l.id],
                  unlocked: campaign.isUnlocked(l, done),
                  isCurrent: l == current,
                ),
            ],
          );
          return Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  row(region.levels.take(5)),
                  row(region.levels.skip(5)),
                  SketchBox(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    child: SketchText(region.description, style: AppText.body),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.level,
    required this.size,
    required this.stars,
    required this.unlocked,
    required this.isCurrent,
  });

  final LevelConfig level;
  final double size;
  final int? stars;
  final bool unlocked;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: unlocked,
    label: '${level.name}, ${!unlocked
        ? 'locked'
        : stars == null
        ? 'ready to play'
        : '$stars stars'}',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: unlocked
          ? () => context.push(Routes.battle(level.id))
          : () => showSketchMessage(context, 'Win the level before this one first!'),
      child: SizedBox.square(
        dimension: size,
        child: SketchBox(
          seed: level.index,
          radius: 26,
          border: isCurrent ? 4.5 : 3,
          padding: const EdgeInsets.all(6),
          color: !unlocked
              ? Palette.disabled
              : isCurrent
              ? Palette.sunshine
              : level.isChampion
              ? Palette.coral
              : Palette.mint,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (!unlocked)
                GameIcon('ui/lock', size: size * 0.32)
              else if (level.isChampion)
                GameIcon('ui/crown', size: size * 0.34)
              else
                SketchText('${level.index}', style: AppText.title.copyWith(fontSize: size * 0.32)),
              SizedBox(
                height: size * 0.28,
                child: Center(
                  child: SketchText(
                    level.isChampion ? 'Champion' : level.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.small.copyWith(color: Palette.ink, fontSize: (size * 0.125).clamp(12, 16), height: 1),
                  ),
                ),
              ),
              if (stars != null)
                StarRow(stars: stars!, size: size * 0.2)
              else if (isCurrent)
                SketchText('Play!', style: AppText.button.copyWith(fontSize: size * 0.15))
              else
                SizedBox(height: size * 0.12),
            ],
          ),
        ),
      ),
    ),
  );
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, required this.size});

  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        GameIcon(i < stars ? 'ui/star' : 'ui/star_empty', size: size),
    ],
  );
}
