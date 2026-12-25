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

class HowToPlayScreen extends ConsumerStatefulWidget {
  const HowToPlayScreen({super.key});

  @override
  ConsumerState<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends ConsumerState<HowToPlayScreen> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final simple = ref.watch(settingsProvider.select((s) => s.simpleThrow));
    final pages = [
      ('Walk', 'Hold the arrows to walk left and right.', FighterAnim.walk, 'ui/arrow'),
      if (simple)
        ('Throw', 'Tap an opponent and your snowball flies to them!', FighterAnim.throwing, 'ui/throw')
      else ...[
        ('Aim', 'Tap AIM. Hold + or - to change power and angle, or just drag.', FighterAnim.aim, 'ui/aim'),
        ('Throw', 'The dots show where your snowball will fly. Tap THROW!', FighterAnim.throwing, 'ui/throw'),
      ],
      ('Dodge', 'A red spot shows where a snowball will land. Dodge away from it, or hop over things!', FighterAnim.dodgeBack, 'ui/dodge'),
      ('Magic', 'Hits and dodges fill your magic. Tap a glowing picture to use it!', FighterAnim.special, 'ui/aurora'),
      ('Stars', 'Win, stay healthy and throw well to earn three stars!', FighterAnim.celebrate, 'ui/star'),
    ];
    final (title, text, anim, icon) = pages[_page];
    return StoryPage(
      title: 'How to Play',
      showCoins: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660, maxHeight: 330),
          child: SketchBox(
            child: Row(
              spacing: 14,
              children: [
                Expanded(
                  flex: 2,
                  child: SketchBox(
                    color: Palette.icyBlue,
                    shadow: false,
                    child: Center(
                      child: FittedBox(
                        child: FighterView(key: ValueKey(anim), id: ref.watch(progressProvider).heroId, anims: [anim, if (!anim.loop) FighterAnim.idle]),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 10,
                        children: [GameIcon(icon, size: 44), SketchText(title, style: AppText.title)],
                      ),
                      SketchText(text, style: AppText.body.copyWith(fontSize: 21), textAlign: TextAlign.center),
                      SketchText('${_page + 1} of ${pages.length}', style: AppText.small),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 12,
                        children: [
                          SketchButton(label: 'Back', color: Palette.snow, onPressed: _page == 0 ? null : () => setState(() => _page--)),
                          SketchButton(
                            label: _page == pages.length - 1 ? 'Got it!' : 'Next',
                            color: Palette.mint,
                            onPressed: () => _page == pages.length - 1 ? Navigator.maybePop(context) : setState(() => _page++),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
