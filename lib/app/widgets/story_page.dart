import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../router/app_router.dart';
import '../theme/palette.dart';
import 'game_icon.dart';
import 'sketch_box.dart';
import 'sketch_button.dart';
import 'story_background.dart';

class CoinBadge extends ConsumerWidget {
  const CoinBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(progressProvider.select((s) => s.coins));
    return Semantics(
      label: '$coins coins',
      excludeSemantics: true,
      child: SketchBox(
        padding: const EdgeInsets.fromLTRB(8, 5, 14, 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GameIcon('ui/coin', size: 28),
            const SizedBox(width: 6),
            SketchText('$coins', style: AppText.button.copyWith(fontSize: 20)),
          ],
        ),
      ),
    );
  }
}

/// Shared frame of every menu screen: scenery, back, title, coins, content.
class StoryPage extends StatelessWidget {
  const StoryPage({
    super.key,
    required this.title,
    required this.child,
    this.region = 'village',
    this.actions = const [],
    this.showCoins = true,
    this.backTo = Routes.home,
  });

  final String title;
  final Widget child;
  final String region;
  final List<Widget> actions;
  final bool showCoins;

  /// Where Back goes when there is nothing to pop.
  final String backTo;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: StoryBackground(
      region: region,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          children: [
            Row(
              children: [
                SketchButton(
                  icon: 'ui/arrow',
                  flipIcon: true,
                  color: Palette.sky,
                  semanticLabel: 'Back',
                  padding: const EdgeInsets.all(8),
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go(backTo),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SketchBox(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SketchText(title, maxLines: 1, style: AppText.title.copyWith(fontSize: 22)),
                      ),
                    ),
                  ),
                ),
                for (final a in actions) ...[const SizedBox(width: 8), a],
                if (showCoins) ...[const SizedBox(width: 10), const CoinBadge()],
              ],
            ),
            const SizedBox(height: 10),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

/// Friendly pop-up used for confirmations and messages.
Future<T?> showSketchDialog<T>(
  BuildContext context, {
  required String title,
  required Widget content,
  required List<Widget> Function(BuildContext context) actions,
}) => showDialog<T>(
  context: context,
  barrierColor: Palette.ink.withValues(alpha: 0.45),
  builder: (context) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SketchBox(
        radius: 26,
        padding: const EdgeInsets.all(18),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SketchText(title, style: AppText.title, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              content,
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: actions(context),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

void showSketchMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(milliseconds: 1900),
        content: Center(
          child: SketchBox(
            color: Palette.sunshine,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: SketchText(text, style: AppText.button, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
}
