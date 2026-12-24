import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/sketch_button.dart';
import '../../app/widgets/story_page.dart';
import '../../core/audio/game_audio.dart';

class MissionsScreen extends ConsumerWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(progressProvider);
    final progress = ref.read(progressProvider.notifier);
    return StoryPage(
      title: "Today's Missions",
      region: 'forest',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 8),
            children: [
              for (final m in progress.todaysMissions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SketchBox(
                    seed: m.goal + m.reward,
                    child: Row(
                      spacing: 12,
                      children: [
                        const GameIcon('ui/scroll', size: 46),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 6,
                            children: [
                              SketchText(m.title, style: AppText.button),
                              SketchBar(
                                value: progress.missionProgress(m) / m.goal,
                                color: Palette.mint,
                                label: '${progress.missionProgress(m)} / ${m.goal}',
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 112,
                          child: progress.isMissionClaimed(m)
                              ? const Center(child: GameIcon('ui/check', size: 44))
                              : SketchButton(
                                  label: '${m.reward}',
                                  icon: 'ui/coin',
                                  semanticLabel: 'Collect ${m.reward} coins',
                                  onPressed: progress.missionProgress(m) < m.goal
                                      ? null
                                      : () {
                                          if (progress.claimMission(m)) {
                                            ref.read(audioProvider).play(Sfx.coin);
                                          }
                                        },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              const Center(
                child: SketchBox(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  child: SketchText('Missions are just for fun. New ones arrive every day!', style: AppText.body),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
