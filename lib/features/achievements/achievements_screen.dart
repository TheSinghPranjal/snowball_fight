import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/story_page.dart';
import '../missions/mission_catalog.dart';

const achievementIcons = {
  'first_snowball': 'ui/throw',
  'perfect_throw': 'ui/aim',
  'snowball_champion': 'ui/trophy',
  'master_dodger': 'items/snow_boots',
  'aurora_expert': 'ui/aurora',
  'ice_dragon_hero': 'ui/iceDragon',
  'star_collector': 'ui/star',
  'four_regions': 'ui/crown',
};

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final save = ref.watch(progressProvider);
    return StoryPage(
      title: 'My Badges',
      region: 'castle',
      child: GridView.builder(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 400,
          mainAxisExtent: 104,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: MissionCatalog.achievements.length,
        itemBuilder: (context, i) {
          final a = MissionCatalog.achievements[i];
          final earned = save.achievements.contains(a.id);
          final count = (save.counters[a.counter.name] ?? 0).clamp(0, a.goal);
          return SketchBox(
            seed: i + 2,
            color: earned ? Palette.sunshine : Palette.snow,
            child: Row(
              spacing: 12,
              children: [
                Opacity(
                  opacity: earned ? 1 : 0.4,
                  child: GameIcon(achievementIcons[a.id]!, size: 58),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 3,
                    children: [
                      SketchText(a.title, style: AppText.button.copyWith(fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                      SketchText(a.description, style: AppText.small.copyWith(color: Palette.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (earned)
                        const SketchText('Earned!', style: AppText.body)
                      else
                        SketchBar(value: count / a.goal, color: Palette.lavender, height: 18, label: '$count / ${a.goal}'),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
