import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snowball_fight/app/router/app_router.dart';

import 'app_harness.dart';

void main() {
  testWidgets('buying takes coins once and is saved', (t) async {
    final app = await pumpApp(t, location: Routes.itemShop, save: midGameSave());
    final coins = app.save.coins, had = app.save.quantityOf('mega_snowball');
    // A slip of the finger must not spend coins.
    await t.tap(find.text('30').first);
    await settle(t);
    await t.tap(find.text('No, thanks'));
    await settle(t);
    expect(app.save.coins, coins);
    await t.tap(find.text('30').first);
    await settle(t);
    await t.tap(find.text('Yes, buy it!'));
    await settle(t);
    expect(app.save.coins, coins - 30);
    expect(app.save.quantityOf('mega_snowball'), had + 2);
    expect(app.saves.data!['coins'], coins - 30);
  });

  testWidgets('a wrong answer keeps the grown-up area closed', (t) async {
    final app = await pumpApp(t, location: Routes.settings, save: midGameSave());
    await t.ensureVisible(find.text('For grown-ups'));
    await t.tap(find.text('For grown-ups'));
    await settle(t);
    expect(find.text('Ask a grown-up!'), findsOneWidget);
    await t.enterText(find.byType(TextField), '1');
    await t.tap(find.text('Continue'));
    await settle(t);
    expect(find.text('Start over'), findsNothing);
    expect(app.save.coins, midGameSave().coins);
  });

  testWidgets('the right answer opens it, and erasing asks twice', (t) async {
    final app = await pumpApp(t, location: Routes.settings, save: midGameSave());
    await t.ensureVisible(find.text('For grown-ups'));
    await t.tap(find.text('For grown-ups'));
    await settle(t);
    final sum = t.widget<Text>(find.textContaining('What is')).data!;
    final n = RegExp(r'\d+').allMatches(sum).map((m) => int.parse(m[0]!)).toList();
    await t.enterText(find.byType(TextField), '${n[0] * n[1]}');
    await t.tap(find.text('Continue'));
    await settle(t);
    await t.tap(find.text('Start over'));
    await settle(t);
    expect(app.save.levelStars, isNotEmpty);
    await t.tap(find.text('Erase'));
    await settle(t);
    expect(app.save.levelStars, isEmpty);
    expect(app.saves.data!['levelStars'], isEmpty);
  });
}
