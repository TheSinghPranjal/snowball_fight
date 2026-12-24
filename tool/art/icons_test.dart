import 'package:flutter_test/flutter_test.dart';

import 'icons.dart';

void main() {
  test('icons', () => Future.wait(icons.keys.map(renderIcon)));
  test('app icon', () async {
    await renderAppIcon('app/icon');
    await renderAppIcon('app/icon_background', pip: false);
    await renderAppIcon('app/icon_foreground', background: false, scale: .62);
  });
}
