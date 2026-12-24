import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snowball_fight/app/bootstrap.dart';
import 'package:snowball_fight/app/providers.dart';
import 'package:snowball_fight/app/router/app_router.dart';
import 'package:snowball_fight/features/gameplay/game/hud_state.dart';
import 'package:snowball_fight/features/gameplay/game/snowball_game.dart';

/// The real app on a real device or simulator: real storage, audio and frames.
/// Starts a new game, plays the first battle by touch, then relaunches.
/// Resets this app's own save, so do not run it over progress you care about.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> until(WidgetTester t, bool Function() done, String what, {int seconds = 20}) async {
    final clock = Stopwatch()..start();
    while (!done()) {
      if (clock.elapsed.inSeconds > seconds) fail('Timed out: $what');
      await t.pump(const Duration(milliseconds: 40));
    }
  }

  bool shown(String text) => find.text(text).evaluate().isNotEmpty;
  ProviderContainer container(WidgetTester t) =>
      ProviderScope.containerOf(t.element(find.text('PLAY')));

  testWidgets('play, win, save and relaunch', (t) async {
    await t.pumpWidget(Bootstrap(key: UniqueKey()));
    await until(t, () => shown('PLAY'), 'home screen');
    container(t).read(progressProvider.notifier).reset();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('PLAY'));

    final games = find.byType(GameWidget<SnowballGame>);
    await until(t, () => games.evaluate().isNotEmpty, 'battle');
    final g = t.widget<GameWidget<SnowballGame>>(games).game!;
    await until(t, () => g.hud.value.phase == BattlePhase.playing, 'battle start');

    final walk = await t.startGesture(t.getCenter(find.bySemanticsLabel('Walk right')));
    await t.pump(const Duration(milliseconds: 300));
    await walk.up();

    final clock = Stopwatch()..start();
    while (g.hud.value.phase == BattlePhase.playing && clock.elapsed.inSeconds < 70) {
      if (g.hud.value.tutorial == TutorialStep.dodge) {
        await t.tap(find.bySemanticsLabel('Dodge left'));
      }
      if (shown('AIM') && g.hud.value.canThrow) {
        await t.tap(find.text('AIM'));
        await t.pump(const Duration(milliseconds: 60));
        // Drag until the landing target sits on the opponent.
        for (var i = 0; i < 12 && g.battle.player.aiming; i++) {
          final e = g.battle.activeEnemies.firstOrNull;
          if (e == null) break;
          final gap = e.x - g.battle.aimGuide.landingX + 25;
          if (gap.abs() < 18) break;
          await t.dragFrom(t.getCenter(games), Offset((gap / 5).clamp(-90, 90), 0), touchSlopX: 0);
          await t.pump(const Duration(milliseconds: 40));
        }
        if (shown('THROW')) await t.tap(find.text('THROW'));
      }
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(g.hud.value.phase, BattlePhase.won);
    await until(t, () => shown('You win!'), 'victory screen');
    await t.pump(const Duration(seconds: 3));
    debugPrint('PLAYED throws=${g.battle.stats.throws} hits=${g.battle.stats.hits} dodges=${g.battle.stats.dodges}');

    // Dark Mode is chosen in Settings and must survive the relaunch too.
    await t.tap(find.text('Levels'));
    await t.pump(const Duration(seconds: 1));
    GoRouter.of(t.element(find.byType(Scaffold).last)).go(Routes.settings);
    await until(t, () => shown('Light or dark?'), 'settings');
    await t.ensureVisible(find.text('Dark'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Dark'));
    await t.pump(const Duration(seconds: 2));
    expect(Theme.of(t.element(find.text('Settings'))).brightness, Brightness.dark);

    // Relaunch: a fresh app that reads the same storage.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(Bootstrap(key: UniqueKey()));
    await until(t, () => shown('PLAY'), 'home after relaunch');
    final save = container(t).read(progressProvider);
    expect(save.levelStars, contains('w1_l01'));
    expect(save.coins, greaterThan(60));
    expect(shown('Continue'), isTrue);
    expect(container(t).read(settingsProvider).themeMode, ThemeMode.dark);
    expect(Theme.of(t.element(find.text('PLAY'))).brightness, Brightness.dark);
    await container(t).read(settingsProvider.notifier).change((s) => s.copyWith(themeMode: ThemeMode.system));
    await container(t).read(audioProvider).dispose();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
