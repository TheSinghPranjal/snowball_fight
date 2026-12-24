import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/palette.dart';
import '../../../../app/widgets/sketch_box.dart';
import '../../../../app/widgets/sketch_button.dart';
import '../../../settings/settings_screen.dart' show SettingSwitch;

class PauseMenu extends ConsumerWidget {
  const PauseMenu({super.key, required this.onResume, required this.onRestart, required this.onLeave});

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final change = ref.read(settingsProvider.notifier).change;
    return ColoredBox(
      color: Palette.ink.withValues(alpha: 0.45),
      child: SafeArea(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 430,
              child: SketchBox(
                radius: 28,
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  children: [
                    const SketchText('Snack break!', style: AppText.title),
                    SizedBox(
                      width: double.infinity,
                      child: SketchButton(label: 'Keep playing', icon: 'ui/play', fontSize: 22, color: Palette.mint, onPressed: onResume),
                    ),
                    Row(
                      spacing: 10,
                      children: [
                        Expanded(child: SketchButton(label: 'Start again', icon: 'ui/retry', color: Palette.sunshine, onPressed: onRestart)),
                        Expanded(child: SketchButton(label: 'Levels', icon: 'ui/map', color: Palette.lavender, onPressed: onLeave)),
                      ],
                    ),
                    Row(
                      spacing: 22,
                      children: [
                        Expanded(child: SettingSwitch('Music', s.music, (v) => change((s) => s.copyWith(music: v)))),
                        Expanded(child: SettingSwitch('Sounds', s.sound, (v) => change((s) => s.copyWith(sound: v)))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
