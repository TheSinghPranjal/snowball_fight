import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/fighter_view.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/story_page.dart';
import '../gameplay/domain/entities/level_config.dart';
import '../gameplay/game/game_assets.dart';

class WorldMapScreen extends ConsumerWidget {
  const WorldMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaign = ref.watch(campaignProvider);
    final save = ref.watch(progressProvider);
    final done = save.completedLevels;
    return StoryPage(
      title: 'World Map',
      child: LayoutBuilder(
        builder: (context, box) {
          final width = ((box.maxWidth - 36) / 4).clamp(196.0, 330.0);
          return Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                spacing: 12,
                children: [
                  for (final (i, r) in campaign.regions.indexed)
                    SizedBox(
                      width: width,
                      height: box.maxHeight.clamp(0, 420).toDouble() - 6,
                      child: _RegionCard(
                        number: i + 1,
                        region: r,
                        boss: campaign.archetypes[r.levels.last.enemies.first.type]!.sprite,
                        unlocked: campaign.isRegionUnlocked(r, done),
                        completed: r.levels.where((l) => done.contains(l.id)).length,
                        stars: r.levels.fold(0, (s, l) => s + (save.levelStars[l.id] ?? 0)),
                        championBeaten: done.contains(r.levels.last.id),
                      ),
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

class _RegionCard extends StatelessWidget {
  const _RegionCard({
    required this.number,
    required this.region,
    required this.boss,
    required this.unlocked,
    required this.completed,
    required this.stars,
    required this.championBeaten,
  });

  final int number;
  final RegionConfig region;
  final String boss;
  final bool unlocked;
  final int completed;
  final int stars;
  final bool championBeaten;

  @override
  Widget build(BuildContext context) {
    final total = region.levels.length;
    final percent = (completed / total * 100).round();
    return Semantics(
      button: true,
      enabled: unlocked,
      label: unlocked
          ? '${region.name}, $percent percent complete, $stars stars'
          : '${region.name}, locked',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: unlocked
            ? () => context.push(Routes.region(region.id))
            : () => showSketchMessage(context, 'Beat the champion before this one first!'),
        child: SketchBox(
          radius: 22,
          seed: number,
          padding: const EdgeInsets.all(9),
          color: unlocked ? Palette.snow : Palette.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: ColorFiltered(
                    colorFilter: unlocked
                        ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                        : ColorFilter.mode(Palette.icyBlue.withValues(alpha: 0.75), BlendMode.srcATop),
                    child: _Postcard(region: region.background, boss: boss),
                  ),
                ),
              ),
              const SizedBox(height: 7),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: SketchText('$number. ${region.name}', style: AppText.button),
              ),
              const SizedBox(height: 3),
              if (unlocked) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const GameIcon('ui/star', size: 19),
                    SketchText(' $stars/${total * 3}', style: AppText.small),
                    const SizedBox(width: 12),
                    Opacity(
                      opacity: championBeaten ? 1 : 0.3,
                      child: const GameIcon('ui/crown', size: 21),
                    ),
                    SketchText(championBeaten ? ' Won!' : ' Champion', style: AppText.small),
                  ],
                ),
                const SizedBox(height: 5),
                SketchBar(value: completed / total, color: Palette.mint, label: '$percent%'),
              ] else
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GameIcon('ui/lock', size: 28),
                    SizedBox(width: 6),
                    SketchText('Locked', style: AppText.body),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A little window onto the region, with its champion in front.
class _Postcard extends StatelessWidget {
  const _Postcard({required this.region, required this.boss});

  final String region;
  final String boss;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final h = box.maxHeight, k = h / 430;
      Widget layer(String asset, double bottom, double height) => Positioned(
        left: -1180 * k + box.maxWidth / 2,
        width: 2400 * k,
        bottom: bottom * k,
        height: height * k,
        child: Image.asset('assets/images/$asset', fit: BoxFit.fill, cacheWidth: 1400),
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/${GameAssets.sky(region)}', fit: BoxFit.cover),
          layer(GameAssets.far(region), 90, 360),
          layer(GameAssets.mid(region), 50, 380),
          layer(GameAssets.ground(region), -170, 260),
          Align(
            alignment: Alignment.bottomRight,
            child: FighterView(id: boss, size: (h * 0.72).clamp(0, box.maxWidth), flip: true),
          ),
        ],
      );
    },
  );
}
