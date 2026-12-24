import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/difficulty.dart';
import 'package:snowball_fight/features/gameplay/domain/entities/special_attack.dart';

import '../helpers/battle_harness.dart';

/// A very young player on Gentle: aims badly and almost never dodges.
/// The game promises they can still finish it.
void main() {
  final campaign = loadCampaign();
  const tries = 6;

  for (final region in campaign.regions) {
    test('${region.name} on Gentle suits a very young child', () async {
      final report = StringBuffer();
      for (final level in region.levels) {
        final specials = {
          for (final l in campaign.levels.take(campaign.levels.indexOf(level)))
            if (l.unlocksSpecial != null)
              SpecialAttackType.values.byName(l.unlocksSpecial!),
        };
        var wins = 0;
        var time = 0.0;
        for (var seed = 0; seed < tries; seed++) {
          final h = await BattleHarness.start(level, campaign: campaign, difficulty: GameDifficulty.easy, seed: seed + 1, specials: specials);
          final bot = ChildBot(h, seed + 90, aimError: 130, dodgeSkill: 0.1);
          final finished = h.runUntil(() {
            bot.step(1 / 60);
            return h.decided.isNotEmpty;
          }, limit: 240);
          expect(finished, isTrue, reason: '${level.id} never ends');
          if (h.decided.single.won) wins++;
          time += h.elapsed;
          h.dispose();
        }
        report.writeln('${level.id.padRight(8)} wins $wins/$tries  ${(time / tries).toStringAsFixed(0)}s');
        expect(wins, greaterThanOrEqualTo(tries ~/ 2), reason: '${level.id} is too hard on Gentle');
      }
      final out = Platform.environment['BOT_REPORT'];
      if (out != null) File('$out/gentle_${region.id}.txt').writeAsStringSync('$report');
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
