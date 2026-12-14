import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'data/app_state.dart';
import 'data/cache_store.dart';
import 'data/news_repository.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Bundled fonts are SIL OFL: list their licenses on the licenses page.
  LicenseRegistry.addLicense(() async* {
    for (final (pkg, file) in const [
      ('Inter', 'OFL-Inter.txt'),
      ('Source Serif 4', 'OFL-SourceSerif4.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        pkg,
      ], await rootBundle.loadString('assets/fonts/$file'));
    }
  });

  // Edge-to-edge drawing, transparent system bars.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Decoded-image cache sized for an image-heavy news feed.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 160 << 20;

  await CacheStore.instance.init();
  await Settings.instance.load(); // theme must be known before first paint
  // Category names load in the background; built-in names cover first paint.
  Services.categories.load();

  runApp(const Potomac24App());

  // Saved articles decode after the first frame; listeners update when done.
  Bookmarks.instance.load();
}

class Potomac24App extends StatelessWidget {
  const Potomac24App({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) => MaterialApp(
        title: 'Potomac24',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: Settings.instance.themeMode,
        // Safety net for very large system font sizes; layouts that must
        // grow with text size measure it themselves (see text_metrics.dart).
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: child!,
        ),
        home: const AppShell(),
      ),
    );
  }
}
