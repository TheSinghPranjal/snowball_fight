import 'package:flutter_test/flutter_test.dart';

import 'scenery.dart';

void main() {
  for (final m in moods) {
    test('scenery ${m.id}', () async {
      await renderSky(m);
      await renderFar(m);
      await renderMid(m);
      await renderGround(m);
      await renderTree(m);
    });
  }
  test('props', renderProps);
  test('effects', renderEffects);
}
