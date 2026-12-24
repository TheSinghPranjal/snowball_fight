import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  _registerLicences();
  runApp(const Bootstrap());
}

/// Lists the bundled fonts on the licences page.
void _registerLicences() {
  LicenseRegistry.addLicense(() async* {
    for (final font in ['PatrickHand', 'Sniglet']) {
      yield LicenseEntryWithLineBreaks(
        [font],
        await rootBundle.loadString('assets/fonts/$font-OFL.txt'),
      );
    }
  });
}
