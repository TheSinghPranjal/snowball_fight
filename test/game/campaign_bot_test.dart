import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/special_attack.dart';

import '../helpers/battle_harness.dart';

/// Plays every battle with an imprecise bot, to catch blockers and balance
/// problems: every level must be winnable, and none may drag on.
void main() {
  final campaign = loadCampaign();
  const tries = 6;

  for (final region in campaign.regions) {
    test('${region.name} can be won by a casual player', () async {
      final report = StringBuffer();
      for (final level in region.levels) {
        var wins = 0, stars = 0;
        var time = 0.0;
        final i = campaign.levels.indexOf(level);
        final specials = {
          for (final l in campaign.levels.take(i))
            if (l.unlocksSpecial != null)
              SpecialAttackType.values.byName(l.unlocksSpecial!),
        };
        for (var seed = 0; seed < tries; seed++) {
          final h = await BattleHarness.start(level, campaign: campaign, seed: seed + 1, specials: specials);
          final bot = ChildBot(h, seed + 50);
          final finished = h.runUntil(() {
            bot.step(1 / 60);
            return h.decided.isNotEmpty;
          }, limit: 240);
          expect(finished, isTrue, reason: '${level.id} never ends');
          time += h.elapsed;
          if (h.decided.single.won) wins++;
          stars += h.decided.single.stars;
          h.dispose();
        }
        report.writeln('${level.id.padRight(8)} wins $wins/$tries  stars ${(stars / tries).toStringAsFixed(1)}  ${(time / tries).toStringAsFixed(0)}s');
        expect(wins, greaterThan(0), reason: '${level.id} looks unwinnable');
      }
      final out = Platform.environment['BOT_REPORT'];
      if (out != null) File('$out/${region.id}.txt').writeAsStringSync('$report');
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
