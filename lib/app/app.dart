import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'router/app_router.dart';
import 'theme/palette.dart';

class SnowballFightApp extends ConsumerStatefulWidget {
  const SnowballFightApp({super.key, this.initialLocation = Routes.home});

  final String initialLocation;

  @override
  ConsumerState<SnowballFightApp> createState() => _SnowballFightAppState();
}

/// Enlarges the whole interface on tablets, so everything stays easy to hit
/// and read. Phones are untouched.
class TabletScale extends StatelessWidget {
  const TabletScale({super.key, required this.child});

  static const double _designHeight = 500;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scale = media.size.shortestSide / _designHeight;
    if (scale <= 1) return child;
    final size = media.size / scale;
    return FittedBox(
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(
          data: media.copyWith(
            size: size,
            devicePixelRatio: media.devicePixelRatio * scale,
            padding: media.padding / scale,
            viewPadding: media.viewPadding / scale,
            viewInsets: media.viewInsets / scale,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SnowballFightAppState extends ConsumerState<SnowballFightApp> {
  late final _router = buildRouter(initialLocation: widget.initialLocation);

  /// Quiet while the app is hidden, whatever screen is showing.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => ref.read(audioProvider).setPaused(paused: true),
    onShow: () => ref.read(audioProvider).setPaused(paused: false),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    // Reads settings now, so audio follows them from the first sound.
    ref.read(settingsProvider);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Snowball Fight',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: ref.watch(settingsProvider.select((s) => s.themeMode)),
    routerConfig: _router,
    // Large system text is respected up to what fits short landscape screens.
    builder: (context, child) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: TabletScale(child: child!),
    ),
  );
}
