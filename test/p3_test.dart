import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:potomac24/data/app_state.dart';
import 'package:potomac24/data/models.dart';
import 'package:potomac24/data/news_repository.dart';
import 'package:potomac24/ui/widgets/feed_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

Post _post(int id) => Post.fromWp({
  'id': id,
  'date': '2026-11-23T08:33:27',
  'link': 'https://potomac24.com/p$id/',
  'title': {'rendered': 'Story $id'},
  'excerpt': {'rendered': ''},
  'content': {'rendered': '<p>Body</p>'},
  'categories': [125],
});

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
  });

  group('recent searches', () {
    test('typing "fund" then "funding" keeps one entry', () {
      final s = Settings.instance;
      s.addRecentSearch('fund');
      s.addRecentSearch('funding');
      expect(s.recentSearches, ['funding']);
    });

    test('newest first, no case-insensitive duplicates, capped at 8', () {
      final s = Settings.instance;
      for (final q in ['AI', 'Space', 'Grant']) {
        s.addRecentSearch(q);
      }
      s.addRecentSearch('ai');
      expect(s.recentSearches.first, 'ai');
      expect(s.recentSearches.where((e) => e.toLowerCase() == 'ai').length, 1);
      for (var i = 0; i < 12; i++) {
        s.addRecentSearch('topic number $i x'); // not prefixes of each other
      }
      expect(s.recentSearches.length, 8);
    });

    test('single characters are not recorded', () {
      Settings.instance.addRecentSearch('a');
      expect(Settings.instance.recentSearches, isEmpty);
    });
  });

  test('bookmarks: clearAll and restore put stories back in order', () async {
    final b = Bookmarks.instance;
    await b.load();
    for (final id in [1, 2, 3]) {
      b.toggle(_post(id)); // newest first → [3, 2, 1]
    }
    final removed = b.clearAll();
    expect(b.items, isEmpty);
    for (var i = 0; i < removed.length; i++) {
      b.restore(removed[i], i);
    }
    expect(b.items.map((p) => p.id), [3, 2, 1]);

    final index = b.items.indexWhere((p) => p.id == 2);
    final two = b.items[index];
    b.toggle(two);
    b.restore(two, index);
    expect(b.items.map((p) => p.id), [3, 2, 1]);
    b.clearAll();
  });

  testWidgets('FeedList shows the error state when the first load fails', (
    tester,
  ) async {
    // flutter_test answers every HTTP request with 400, so the load fails.
    final c = FeedController(cacheKey: 'test', persist: false);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedList(controller: c, heroScope: 'test'),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (var i = 0; i < 50 && c.status != FeedStatus.error; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump();
    expect(c.status, FeedStatus.error);
    expect(find.text("Can't load stories"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
