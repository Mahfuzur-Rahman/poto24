// Dev-only entry point for visual QA (not used by the app build).
// flutter build web -t lib/preview_main.dart
// URL params: ?theme=dark&screen=article|section|sections|settings
import 'package:flutter/material.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'data/cache_store.dart';
import 'data/news_repository.dart';
import 'ui/article/article_screen.dart';
import 'ui/home/sections_screen.dart';
import 'ui/settings/settings_screen.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CacheStore.instance.init();
  await Settings.instance.load();
  await Services.categories.load();
  final q = Uri.base.queryParameters;
  final dark = q['theme'] == 'dark';

  Widget home = const AppShell();
  switch (q['screen']) {
    case 'article':
      final page = await Services.api.posts(perPage: 1, category: 228);
      home = ArticleScreen(post: page.posts.first);
    case 'section':
      home = const SectionScreen(section: Section(125, 'Community News', ''));
    case 'sections':
      home = const SectionsScreen();
    case 'settings':
      home = const SettingsScreen();
  }

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: home,
    ),
  );
}
