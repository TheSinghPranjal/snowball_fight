import 'dart:math' as math;

import 'package:flutter/services.dart';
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
import '../gameplay/domain/entities/difficulty.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final change = ref.read(settingsProvider.notifier).change;
    final screen = MediaQuery.sizeOf(context);
    final upright = screen.height > screen.width;
    return StoryPage(
      title: 'Settings',
      region: 'bay',
      showCoins: false,
      actions: [
        SketchButton(
          label: 'How to play',
          color: Palette.mint,
          onPressed: () => context.push(Routes.howToPlay),
        ),
      ],
      child: Flex(
        direction: upright ? Axis.vertical : Axis.horizontal,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Flexible(
            flex: upright ? 4 : 1,
            fit: upright ? FlexFit.loose : FlexFit.tight,
            child: SketchBox(
              child: ListView(
                shrinkWrap: upright,
                padding: EdgeInsets.zero,
                children: [
                  SettingSwitch('Music', s.music, (v) => change((s) => s.copyWith(music: v))),
                  SettingSwitch('Sounds', s.sound, (v) => change((s) => s.copyWith(sound: v))),
                  SettingSwitch('Vibration', s.vibration, (v) => change((s) => s.copyWith(vibration: v))),
                  const SizedBox(height: 10),
                  const SketchText('How tricky?', style: AppText.button),
                  const SizedBox(height: 6),
                  Row(
                    spacing: 8,
                    children: [
                      for (final d in GameDifficulty.values)
                        Expanded(
                          child: Semantics(
                            selected: d == s.difficulty,
                            child: SketchButton(
                              label: d.label,
                              fontSize: 16,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                              color: d == s.difficulty ? Palette.sunshine : Palette.icyBlue,
                              icon: d == s.difficulty ? 'ui/check' : null,
                              iconSize: 20,
                              onPressed: () => change((s) => s.copyWith(difficulty: d)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Flexible(
            flex: upright ? 5 : 1,
            fit: upright ? FlexFit.loose : FlexFit.tight,
            child: SketchBox(
              child: ListView(
                shrinkWrap: upright,
                padding: EdgeInsets.zero,
                children: [
                  SettingSwitch('Easy throw', s.simpleThrow, (v) => change((s) => s.copyWith(simpleThrow: v)), hint: 'Tap an opponent to throw at them.'),
                  SettingSwitch('Let go to throw', s.releaseToThrow, (v) => change((s) => s.copyWith(releaseToThrow: v)), hint: 'Lift your finger to throw.'),
                  SettingSwitch('Dodge helper', s.dodgeHelper, (v) => change((s) => s.copyWith(dodgeHelper: v)), hint: 'Shows where snowballs will land.'),
                  const SizedBox(height: 4),
                  const SketchText('Light or dark?', style: AppText.button),
                  const SizedBox(height: 4),
                  Row(
                    spacing: 8,
                    children: [
                      for (final (mode, label) in const [
                        (ThemeMode.light, 'Light'),
                        (ThemeMode.dark, 'Dark'),
                        (ThemeMode.system, 'System'),
                      ])
                        Expanded(
                          child: Semantics(
                            selected: mode == s.themeMode,
                            child: SketchButton(
                              label: label,
                              semanticLabel: mode == ThemeMode.system ? 'Same as device' : '$label mode',
                              fontSize: 16,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                              color: mode == s.themeMode ? Palette.sunshine : Palette.icyBlue,
                              icon: mode == s.themeMode ? 'ui/check' : null,
                              iconSize: 20,
                              onPressed: () => change((s) => s.copyWith(themeMode: mode)),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SketchButton(
                    label: 'For grown-ups',
                    icon: 'ui/lock',
                    color: Palette.lavender,
                    onPressed: () => _grownUps(context, ref),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _grownUps(BuildContext context, WidgetRef ref) async {
    if (await showParentGate(context) != true || !context.mounted) return;
    final reset = await showSketchDialog<bool>(
      context,
      title: 'For grown-ups',
      content: const SketchText(
        'This game works offline. It has no adverts, purchases, chat or '
        'accounts, and it collects no personal information. Progress is '
        'saved on this device.',
        style: AppText.body,
        textAlign: TextAlign.center,
      ),
      actions: (context) => [
        SketchButton(label: 'Licences', color: Palette.icyBlue, onPressed: () => showLicensePage(context: context, applicationName: 'Snowball Fight')),
        SketchButton(label: 'Start over', color: Palette.coral, onPressed: () => Navigator.pop(context, true)),
        SketchButton(label: 'Done', color: Palette.mint, onPressed: () => Navigator.pop(context, false)),
      ],
    );
    if (reset != true || !context.mounted) return;
    final sure = await showSketchDialog<bool>(
      context,
      title: 'Erase all progress?',
      content: const SketchText(
        'Coins, items, stars and badges will be gone for good.',
        style: AppText.body,
        textAlign: TextAlign.center,
      ),
      actions: (context) => [
        SketchButton(label: 'Keep playing', color: Palette.mint, onPressed: () => Navigator.pop(context, false)),
        SketchButton(label: 'Erase', color: Palette.coral, onPressed: () => Navigator.pop(context, true)),
      ],
    );
    if (sure != true || !context.mounted) return;
    ref.read(progressProvider.notifier).reset();
    showSketchMessage(context, 'A fresh new winter begins!');
  }
}

class SettingSwitch extends StatelessWidget {
  const SettingSwitch(this.label, this.value, this.onChanged, {super.key, this.hint});

  final String label;
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SketchText(label, style: AppText.button),
                    if (hint != null) SketchText(hint!, style: AppText.small),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 78,
                height: 36,
                child: SketchBox(
                  radius: 18,
                  shadow: false,
                  color: value ? Palette.mint : Palette.disabled,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Words as well as colour, so state never relies on hue.
                      Align(
                        alignment: value ? const Alignment(-0.6, 0) : const Alignment(0.6, 0),
                        child: SketchText(value ? 'On' : 'Off', style: AppText.small.copyWith(color: Palette.ink)),
                      ),
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 160),
                        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                        child: const GameIcon('effects/ball_normal', size: 28),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A sum that is quick for adults and hard for young children.
Future<bool?> showParentGate(BuildContext context) {
  final r = math.Random();
  final a = 6 + r.nextInt(4), b = 12 + r.nextInt(7);
  final input = TextEditingController();
  return showSketchDialog<bool>(
    context,
    title: 'Ask a grown-up!',
    content: Column(
      spacing: 8,
      children: [
        SketchText('What is $a x $b?', style: AppText.title),
        SizedBox(
          width: 130,
          child: Builder(builder: (context) => TextField(
            controller: input,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
            textAlign: TextAlign.center,
            style: SketchText.adapt(context, AppText.title),
            decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          )),
        ),
      ],
    ),
    actions: (context) => [
      SketchButton(label: 'Back', color: Palette.snow, onPressed: () => Navigator.pop(context, false)),
      SketchButton(label: 'Continue', color: Palette.mint, onPressed: () => Navigator.pop(context, int.tryParse(input.text) == a * b)),
    ],
  ).whenComplete(() => Future<void>.delayed(const Duration(milliseconds: 400), input.dispose));
}
