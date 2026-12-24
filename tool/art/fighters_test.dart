import 'package:flutter_test/flutter_test.dart';

import 'fighters.dart';

void main() {
  for (final k in looks) {
    test('sheet ${k.id}', () => renderFighterSheet(k));
  }
}
