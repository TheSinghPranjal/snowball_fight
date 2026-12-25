import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/bootstrap.dart';
import '../../app/providers.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/fighter_view.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/sketch_button.dart';
import '../../app/widgets/story_background.dart';
import '../../app/widgets/story_page.dart';
import '../../core/audio/game_audio.dart';
import '../gameplay/game/animation/fighter_anim.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(audioProvider).playMusic(Music.home);
  }

  @override
  Widget build(BuildContext context) {
    final save = ref.watch(progressProvider);
    final progress = ref.read(progressProvider.notifier);
    final campaign = ref.watch(campaignProvider);
    final next = campaign.levels.firstWhere(
      (l) => !save.levelStars.containsKey(l.id),
      orElse: () => campaign.levels.last,
    );
    final missionReady = progress.todaysMissions.any(
      (m) =>
          progress.missionProgress(m) >= m.goal && !progress.isMissionClaimed(m),
    );

    Widget side(String label, String icon, String route, Color color, {bool badge = false}) =>
        SizedBox(
          width: 104,
          child: SketchButton(
            label: label,
            icon: icon,
            vertical: true,
            iconSize: 32,
            fontSize: 15,
            color: color,
            badge: badge,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            onPressed: () => context.push(route),
          ),
        );

    // Upright tablets have the whole sky free for a big title.
    final screen = MediaQuery.sizeOf(context);
    final upright = screen.height > screen.width;

    return Scaffold(
      body: StoryBackground(
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            children: [
              Row(
                children: [
                  _PlayerCard(name: save.playerName, hero: save.heroId, stars: save.totalStars),
                  const Spacer(),
                  const CoinBadge(),
                  const SizedBox(width: 8),
                  SketchButton(
                    icon: 'ui/gear',
                    semanticLabel: 'Settings',
                    color: Palette.snow,
                    padding: const EdgeInsets.all(8),
                    onPressed: () => context.push(Routes.settings),
                  ),
                ],
              ),
              if (upright)
                const Padding(
                  padding: EdgeInsets.only(top: 90),
                  child: FittedBox(child: GameLogo(size: 58)),
                ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _SideColumn([
                      side('World Map', 'ui/map', Routes.map, Palette.mint),
                      side('Shop', 'ui/shop', Routes.itemShop, Palette.coral),
                      side('My Bag', 'ui/bag', Routes.inventory, Palette.lavender),
                    ]),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.bottomCenter,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!upright) const GameLogo(size: 44),
                            FighterView(
                              id: save.heroId,
                              size: 178,
                              anims: const [
                                FighterAnim.idle,
                                FighterAnim.idle,
                                FighterAnim.wave,
                                FighterAnim.wave,
                                FighterAnim.idle,
                                FighterAnim.celebrate,
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _PulsingPlay(
                                  // First-time players go straight into the
                                  // tutorial battle; others pick a level.
                                  onPressed: () => context.push(
                                    save.levelStars.isEmpty
                                        ? Routes.battle(next.id)
                                        : Routes.region(next.regionId),
                                  ),
                                ),
                                if (save.levelStars.isNotEmpty) ...[
                                  const SizedBox(width: 12),
                                  SketchButton(
                                    label: 'Continue',
                                    color: Palette.mint,
                                    onPressed: () => context.push(
                                      Routes.battle(save.lastLevelId ?? next.id),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _SideColumn([
                      side('Daily Gift', 'ui/gift', Routes.daily, Palette.sunshine, badge: progress.canClaimDaily),
                      side('Missions', 'ui/scroll', Routes.missions, Palette.icyBlue, badge: missionReady),
                      side('Badges', 'ui/trophy', Routes.achievements, Palette.mint),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideColumn extends StatelessWidget {
  const _SideColumn(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.bottomCenter,
    child: Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(mainAxisSize: MainAxisSize.min, spacing: 9, children: children),
    ),
  );
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.name, required this.hero, required this.stars});

  final String name;
  final String hero;
  final int stars;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Profile: $name, $stars stars',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: () => context.push(Routes.profile),
      child: SketchBox(
        padding: const EdgeInsets.fromLTRB(6, 4, 16, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroPortrait(id: hero, size: 40),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SketchText(name, style: AppText.button.copyWith(fontSize: 16)),
                Row(
                  children: [
                    const GameIcon('ui/star', size: 16),
                    const SizedBox(width: 3),
                    SketchText('$stars', style: AppText.small),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// A fighter's face, cropped from the first frame of its sheet.
class HeroPortrait extends StatelessWidget {
  const HeroPortrait({super.key, required this.id, required this.size});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipRect(
      child: OverflowBox(
        maxWidth: size * 1.9,
        maxHeight: size * 1.9,
        alignment: const Alignment(0.05, -0.72),
        child: FighterView(id: id, size: size * 1.9),
      ),
    ),
  );
}

class _PulsingPlay extends StatefulWidget {
  const _PulsingPlay({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_PulsingPlay> createState() => _PulsingPlayState();
}

class _PulsingPlayState extends State<_PulsingPlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: Tween(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    ),
    child: SketchButton(
      label: 'PLAY',
      icon: 'ui/play',
      iconSize: 34,
      fontSize: 34,
      radius: 34,
      color: Palette.coral,
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 10),
      onPressed: widget.onPressed,
    ),
  );
}
