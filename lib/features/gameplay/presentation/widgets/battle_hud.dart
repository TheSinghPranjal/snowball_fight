import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/palette.dart';
import '../../../../app/widgets/game_icon.dart';
import '../../../../app/widgets/sketch_box.dart';
import '../../../../app/widgets/sketch_button.dart';
import '../../domain/entities/game_item.dart';
import '../../domain/entities/special_attack.dart';
import '../../game/hud_state.dart';
import '../../game/snowball_game.dart';
import 'hud_buttons.dart';

/// Everything drawn over the battlefield. Controls sit on the empty snow below
/// the characters; status sits in the sky above them.
class BattleHud extends ConsumerWidget {
  const BattleHud({super.key, required this.game, required this.onPause});

  final SnowballGame game;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final release = ref.watch(settingsProvider.select((s) => s.releaseToThrow));
    final simple = game.setup.simpleThrow;
    // TabletScale already enlarges tablets; this only fits phone sizes.
    final size = MediaQuery.sizeOf(context);
    final upright = size.height > size.width;
    final k = upright
        ? (size.width / 500).clamp(0.7, 0.96)
        : math.min(size.shortestSide / 390, size.width / 670).clamp(0.82, 1.05);
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: simple ? (d) => game.throwAt(d.localPosition) : null,
          onPanStart: simple ? null : (_) => game.beginAim(),
          onPanUpdate: simple
              ? null
              : (d) => game.adjustAim(d.delta.dx / k, d.delta.dy / k),
          onPanEnd: simple || !release ? null : (_) => game.throwSnowball(),
        ),
        SafeArea(
          minimum: EdgeInsets.fromLTRB(14 * k, 8 * k, 14 * k, 10 * k),
          child: ValueListenableBuilder(
            valueListenable: game.hud,
            builder: (context, hud, _) => Stack(
              children: [
                Align(alignment: Alignment.topLeft, child: _PlayerStatus(game: game, hud: hud, k: k)),
                Align(
                  alignment: Alignment.topRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10 * k,
                    children: [
                      _TeamStatus(hud: hud, objective: game.setup.level.objective, k: k),
                      SketchButton(
                        icon: 'ui/pause',
                        semanticLabel: 'Pause',
                        color: Palette.sky,
                        iconSize: 26 * k,
                        padding: EdgeInsets.all(9 * k),
                        onPressed: onPause,
                      ),
                    ],
                  ),
                ),
                if (hud.phase == BattlePhase.intro) const Center(child: _Intro()),
                if (hud.phase == BattlePhase.playing && hud.tutorial != TutorialStep.done)
                  // On the empty snow between the controls; it moves up while
                  // the aim controls need that space.
                  Positioned(
                    left: upright ? 0 : (hud.aiming ? 226 : 276) * k,
                    right: upright ? 0 : (hud.aiming ? 272 : 152) * k,
                    top: upright ? 170 * k : (hud.aiming ? 52 * k : null),
                    bottom: upright || hud.aiming ? null : 0,
                    child: Center(
                      child: _TutorialBubble(step: hud.tutorial, simple: simple, k: k),
                    ),
                  ),
                if (hud.phase == BattlePhase.playing && hud.tutorial != TutorialStep.done)
                  Align(
                    alignment: upright ? const Alignment(0, -0.74) : Alignment.topCenter,
                    child: SketchButton(
                      label: 'Skip lesson',
                      fontSize: 15,
                      color: Palette.snow,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      onPressed: game.skipTutorial,
                    ),
                  ),
                if (hud.phase == BattlePhase.playing)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: _Controls(game: game, hud: hud, simple: simple, k: k, upright: upright),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayerStatus extends StatelessWidget {
  const _PlayerStatus({required this.game, required this.hud, required this.k});

  final SnowballGame game;
  final HudState hud;
  final double k;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: 6 * k,
    children: [
      Semantics(
        label: 'Health ${(hud.playerHealth * 100).round()} percent',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4 * k,
          children: [
            GameIcon('ui/heart', size: 32 * k),
            SizedBox(
              width: 170 * k,
              child: SketchBar(
                value: hud.playerHealth,
                height: 24 * k,
                color: hud.playerHealth > 0.5
                    ? Palette.mint
                    : hud.playerHealth > 0.25
                    ? Palette.sunshine
                    : Palette.coral,
                label: hud.chilled ? 'Brrr!' : null,
              ),
            ),
          ],
        ),
      ),
      // The three-level magic meter doubles as the special attack buttons.
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6 * k,
        children: [
          for (final s in SpecialAttackType.values)
            SpecialButton(
              type: s,
              size: 50 * k,
              charge: (hud.mana - (s.manaCost - 1)).clamp(0, 1).toDouble(),
              unlocked: game.setup.unlockedSpecials.contains(s),
              ready: game.setup.unlockedSpecials.contains(s) && hud.mana >= s.manaCost && hud.specialCooldown == 0,
              onPressed: () => game.castSpecial(s),
            ),
        ],
      ),
    ],
  );
}

class _TeamStatus extends StatelessWidget {
  const _TeamStatus({required this.hud, required this.objective, required this.k});

  final HudState hud;
  final String objective;
  final double k;

  @override
  Widget build(BuildContext context) {
    final boss = hud.enemies.where((e) => e.isBoss).firstOrNull;
    final left = hud.enemies.length;
    final health = hud.enemiesTotal == 0
        ? 1.0
        : hud.enemies.fold(0.0, (s, e) => s + e.health) / hud.enemiesTotal;
    return SizedBox(
      width: 200 * k,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 4 * k,
        children: [
          SketchBar(value: health, color: Palette.coral, height: 24 * k, label: boss?.name ?? (hud.enemiesTotal == 0 ? '' : '$left of ${hud.enemiesTotal} left')),
          SketchBox(
            padding: EdgeInsets.symmetric(horizontal: 10 * k, vertical: 2 * k),
            shadow: false,
            border: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SketchText(objective, style: AppText.small.copyWith(color: Palette.ink, fontSize: 15 * k)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.game, required this.hud, required this.simple, required this.k, required this.upright});

  /// Two rows on tall screens, one on wide ones.
  final bool upright;

  final SnowballGame game;
  final HudState hud;
  final bool simple;
  final double k;

  @override
  Widget build(BuildContext context) {
    final hint = hud.tutorial;
    final aimHint = hint == TutorialStep.aim || hint == TutorialStep.throwIt;
    final walk = [
      for (final d in [-1, 1])
        HoldButton(
          size: 62 * k,
          label: d < 0 ? 'Walk left' : 'Walk right',
          icon: 'ui/arrow',
          flip: d < 0,
          highlight: hint == TutorialStep.move,
          onChanged: (down) => game.setMove(down ? d : 0),
        ),
    ];
    final dodge = [
      for (final d in [-1, 1])
        CooldownButton(
          size: 54 * k,
          label: '${hud.hopDirection == d ? 'Hop' : 'Dodge'} ${d < 0 ? 'left' : 'right'}',
          icon: 'ui/dodge',
          text: hud.hopDirection == d ? 'HOP' : null,
          flip: d < 0,
          color: hud.hopDirection == d ? Palette.mint : Palette.lavender,
          cooldown: hud.dodgeCooldown,
          highlight: hint == TutorialStep.dodge || hud.hopDirection == d,
          onPressed: () => game.dodge(d),
        ),
    ];
    // Aim controls take the place of the item tray while aiming.
    final middle = hud.aiming
        ? [_AimPanel(game: game, hud: hud, k: k, highlight: hint == TutorialStep.adjust)]
        : [
            for (final item in hud.items)
              CooldownButton(
                size: 50 * k,
                label: '${ItemCatalog.byId(item.id)!.name}, ${item.quantity} left',
                icon: 'items/${item.id}',
                color: item.active ? Palette.sunshine : Palette.snow,
                cooldown: item.cooldown,
                count: item.quantity,
                highlight: item.active,
                onPressed: item.quantity > 0 ? () => game.useItem(item.id) : null,
              ),
          ];
    final fire = [
      if (hud.aiming)
        CooldownButton(
          size: 48 * k,
          label: 'Cancel aim',
          text: 'Stop',
          color: Palette.snow,
          onPressed: game.cancelAim,
        ),
      CooldownButton(
        size: 80 * k,
        label: hud.aiming || simple ? 'Throw' : 'Aim',
        text: hud.aiming || simple ? 'THROW' : 'AIM',
        icon: hud.aiming || simple ? 'ui/throw' : 'ui/aim',
        color: hud.aiming || simple ? Palette.coral : Palette.sunshine,
        highlight: aimHint,
        onPressed: !hud.canThrow
            ? null
            : simple
            ? game.throwAtNearest
            : hud.aiming
            ? game.throwSnowball
            : game.beginAim,
      ),
    ];
    Widget row(List<Widget> children) => Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8 * k,
      children: children,
    );
    if (upright) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 14 * k,
        children: [
          row([...dodge, const Spacer(), ...middle]),
          row([...walk, const Spacer(), ...fire]),
        ],
      );
    }
    return row([
      ...walk,
      SizedBox(width: 2 * k),
      ...dodge,
      const Spacer(),
      ...middle,
      SizedBox(width: 2 * k),
      ...fire,
    ]);
  }
}

/// Power and height of the throw, on buttons a child can see and hold.
class _AimPanel extends StatelessWidget {
  const _AimPanel({required this.game, required this.hud, required this.k, required this.highlight});

  final SnowballGame game;
  final HudState hud;
  final double k;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    Widget line(String name, String less, String more, double value, Color color, ValueChanged<int> hold) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5 * k,
      children: [
        HoldButton(size: 39 * k, label: less, text: '-', highlight: highlight, onChanged: (down) => hold(down ? -1 : 0)),
        SizedBox(
          width: 84 * k,
          child: Semantics(
            label: '$name ${(value * 100).round()} percent',
            excludeSemantics: true,
            child: SketchBar(value: value, color: color, height: 26 * k, label: name),
          ),
        ),
        HoldButton(size: 39 * k, label: more, text: '+', highlight: highlight, onChanged: (down) => hold(down ? 1 : 0)),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 5 * k,
      children: [
        line('Power', 'Less power', 'More power', hud.aimPower, Palette.coral, game.holdPower),
        line('Angle', 'Lower angle', 'Higher angle', hud.aimAngle, Palette.sky, game.holdAngle),
      ],
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.4, end: 1.0),
    duration: const Duration(milliseconds: 600),
    curve: Curves.elasticOut,
    builder: (_, v, child) => Transform.scale(scale: v, child: child),
    child: SketchBox(
      color: Palette.sunshine,
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 12),
      child: SketchText('Ready, steady...', style: AppText.title.copyWith(fontSize: 34)),
    ),
  );
}

class _TutorialBubble extends StatelessWidget {
  const _TutorialBubble({required this.step, required this.simple, required this.k});

  final TutorialStep step;
  final bool simple;
  final double k;

  @override
  Widget build(BuildContext context) {
    final (icon, text) = switch (step) {
      TutorialStep.move => ('ui/arrow', 'Hold an arrow to walk!'),
      _ when simple && step != TutorialStep.dodge => ('ui/throw', 'Now tap the other team to throw!'),
      TutorialStep.aim => ('ui/aim', 'Tap AIM to make a snowball!'),
      TutorialStep.adjust => ('ui/aim', 'Use + and - to throw farther or higher!'),
      TutorialStep.throwIt => ('ui/throw', 'Point the target at them, then tap THROW!'),
      TutorialStep.dodge || TutorialStep.done => ('ui/dodge', 'Nice hit! Now DODGE away from the red spot!'),
    };
    return SketchBox(
      color: Palette.sunshine,
      padding: EdgeInsets.symmetric(horizontal: 12 * k, vertical: 8 * k),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10 * k,
        children: [
          GameIcon(icon, size: 34 * k),
          Flexible(child: SketchText(text, style: AppText.button.copyWith(fontSize: 16 * k))),
        ],
      ),
    );
  }
}
