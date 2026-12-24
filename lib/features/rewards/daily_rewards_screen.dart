import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/sketch_button.dart';
import '../../app/widgets/story_page.dart';
import '../../core/audio/game_audio.dart';
import '../missions/mission_catalog.dart';

class DailyRewardsScreen extends ConsumerWidget {
  const DailyRewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final save = ref.watch(progressProvider);
    final progress = ref.read(progressProvider.notifier);
    final days = DailyRewards.coins.length;
    final ready = progress.canClaimDaily;
    // After claiming day 7 the full card stays visible until tomorrow.
    final position = !ready && save.dailyIndex > 0 && save.dailyIndex % days == 0
        ? days
        : save.dailyIndex % days;
    return StoryPage(
      title: 'Daily Gift',
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              Row(
                spacing: 8,
                children: [
                  for (var i = 0; i < days; i++)
                    SizedBox(
                      width: 96,
                      height: 132,
                      child: SketchBox(
                        seed: i,
                        padding: const EdgeInsets.all(6),
                        color: i < position
                            ? Palette.mint
                            : i == position && ready
                            ? Palette.sunshine
                            : Palette.snow,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            SketchText('Gift ${i + 1}', style: AppText.small.copyWith(color: Palette.ink)),
                            GameIcon(
                              i < position
                                  ? 'ui/check'
                                  : DailyRewards.bonusItems[i] != null
                                  ? 'items/${DailyRewards.bonusItems[i]}'
                                  : 'ui/coin',
                              size: 46,
                            ),
                            SketchText(
                              '+${DailyRewards.coins[i]}',
                              style: AppText.button.copyWith(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              SketchButton(
                label: ready ? 'Open my gift!' : 'Come back tomorrow',
                icon: 'ui/gift',
                iconSize: 34,
                fontSize: 22,
                color: Palette.coral,
                onPressed: ready
                    ? () {
                        if (progress.claimDaily()) ref.read(audioProvider).play(Sfx.coin);
                      }
                    : null,
              ),
              const SketchBox(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                child: SketchText('Miss a day? No problem, your next gift waits for you.', style: AppText.body),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
