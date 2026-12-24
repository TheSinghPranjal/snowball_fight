import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/fighter_view.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/sketch_button.dart';
import '../../app/widgets/story_page.dart';
import '../gameplay/game/animation/fighter_anim.dart';
import '../missions/mission_catalog.dart';

const heroes = {'pip': 'Pip', 'poppy': 'Poppy', 'moss': 'Moss'};

/// Ready-made names, so children never type anything personal.
const snowNames = [
  'Snow Star', 'Frosty Fox', 'Captain Cocoa', 'Mitten Hero', 'Icy Comet',
  'Penguin Pal', 'Snowy Owl', 'Winter Wizard', 'Super Scarf', 'Jolly Yeti',
];

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final save = ref.watch(progressProvider);
    final progress = ref.read(progressProvider.notifier);
    final campaign = ref.watch(campaignProvider);
    int count(GameCounter c) => save.counters[c.name] ?? 0;
    final nameIndex = snowNames.indexOf(save.playerName);

    Widget stat(String icon, String label, String value) => Row(
      spacing: 8,
      children: [
        GameIcon(icon, size: 26),
        Expanded(child: SketchText(label, style: AppText.body)),
        SketchText(value, style: AppText.button),
      ],
    );

    return StoryPage(
      title: 'My Profile',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Expanded(
            flex: 3,
            child: SketchBox(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 8,
                    children: [
                      SketchButton(
                        icon: 'ui/retry',
                        semanticLabel: 'Try another name',
                        color: Palette.lavender,
                        padding: const EdgeInsets.all(8),
                        onPressed: () => progress.setName(snowNames[(nameIndex + 1) % snowNames.length]),
                      ),
                      Flexible(child: SketchText(save.playerName, style: AppText.title)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Row(
                      spacing: 8,
                      children: [
                        for (final h in heroes.entries)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: save.heroId == h.key,
                              label: 'Play as ${h.value}',
                              excludeSemantics: true,
                              child: GestureDetector(
                                onTap: () => progress.setHero(h.key),
                                child: SketchBox(
                                  color: save.heroId == h.key ? Palette.sunshine : Palette.icyBlue,
                                  border: save.heroId == h.key ? 5 : 2.5,
                                  padding: const EdgeInsets.all(4),
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: FittedBox(
                                          child: FighterView(
                                            id: h.key,
                                            anims: [save.heroId == h.key ? FighterAnim.wave : FighterAnim.idle],
                                          ),
                                        ),
                                      ),
                                      SketchText(h.value, style: AppText.button),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: SketchBox(
              child: SingleChildScrollView(
                child: Column(
                  spacing: 9,
                  children: [
                    stat('ui/star', 'Stars', '${save.totalStars}/${campaign.levels.length * 3}'),
                    stat('ui/map', 'Battles won', '${save.levelStars.length}/${campaign.levels.length}'),
                    stat('ui/crown', 'Champions', '${count(GameCounter.champions)}/4'),
                    stat('ui/throw', 'Snowball hits', '${count(GameCounter.hits)}'),
                    stat('items/snow_boots', 'Dodges', '${count(GameCounter.dodges)}'),
                    stat('ui/trophy', 'Badges', '${save.achievements.length}/${MissionCatalog.achievements.length}'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
