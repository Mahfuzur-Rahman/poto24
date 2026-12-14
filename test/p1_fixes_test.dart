import 'package:flutter_test/flutter_test.dart';
import 'package:potomac24/data/models.dart';
import 'package:potomac24/data/news_repository.dart';
import 'package:potomac24/ui/article/links.dart';

Map<String, dynamic> _wp(String content) => {
  'id': 7,
  'date': '2026-11-23T08:33:27',
  'link': 'https://potomac24.com/x/',
  'title': {'rendered': 'T'},
  'excerpt': {'rendered': ''},
  'content': {'rendered': content},
  'categories': [125],
};

void main() {
  group('Post.readingMinutes', () {
    final long = '<p>${List.filled(500, 'word').join(' ')}</p>';

    test('is computed when parsed and survives the cache round-trip', () {
      final p = Post.fromWp(_wp(long));
      expect(p.readingMinutes, 3); // 500 / 220 → 3
      final json = p.toJson();
      expect(json['rm'], 3);
      expect(Post.fromJson(json).readingMinutes, 3);
    });

    test('old cached JSON without "rm" still works', () {
      final json = Post.fromWp(_wp(long)).toJson()..remove('rm');
      expect(Post.fromJson(json).readingMinutes, 3);
    });
  });

  group('potomac24PostSlug', () {
    String? slug(String url) => potomac24PostSlug(Uri.parse(url));

    test('recognises article links', () {
      expect(slug('https://potomac24.com/dc-chamber-day/'), 'dc-chamber-day');
      expect(
        slug('https://www.potomac24.com/news/dc-chamber-day'),
        'dc-chamber-day',
      );
      expect(
        slug('https://potomac24.com/dc-chamber-day/?utm_source=x'),
        'dc-chamber-day',
      );
    });

    test('ignores non-article links', () {
      expect(slug('https://potomac24.com/'), isNull);
      expect(slug('https://potomac24.com/category/business/'), isNull);
      expect(slug('https://potomac24.com/tag/ai/'), isNull);
      expect(slug('https://potomac24.com/wp-content/uploads/a.pdf'), isNull);
      expect(slug('https://example.com/dc-chamber-day/'), isNull);
      expect(slug('mailto:news@potomac24.com'), isNull);
    });
  });

  group('CategoryNames.sectionFor', () {
    Post post(List<int> cats) =>
        Post.fromJson({...Post.fromWp(_wp('')).toJson(), 'cat': cats});
    final names = CategoryNames();

    test('finds a section category directly', () {
      expect(names.sectionFor(post([179]))?.name, 'Entrepreneurship');
    });

    test('skips layout-only categories', () {
      expect(names.sectionFor(post([181, 173, 130]))?.name, 'Tech – AI');
    });

    test('resolves sub-categories via the bundled tree', () {
      // 164 "Arts & Culture" sits under 126 "Lifestyle".
      expect(names.sectionFor(post([164]))?.name, 'Lifestyle');
    });

    test('returns null when no section is known', () {
      expect(names.sectionFor(post([99999])), isNull);
    });
  });
}
