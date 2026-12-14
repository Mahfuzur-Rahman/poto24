import 'package:flutter_test/flutter_test.dart';
import 'package:potomac24/core/html_text.dart';
import 'package:potomac24/data/models.dart';

void main() {
  group('HtmlText', () {
    test('decodes entities and strips tags', () {
      expect(
        HtmlText.plain('<p>Arts &amp; Culture&#8217;s &#x2013; <b>big</b></p>'),
        'Arts & Culture’s – big',
      );
    });

    test('cleans WordPress excerpt tail', () {
      expect(HtmlText.excerpt('<p>Hello world [&hellip;]</p>'), 'Hello world…');
    });
  });

  group('FeaturedImage.pick', () {
    const img = FeaturedImage([
      ImageVariant('a', 150, 150),
      ImageVariant('b', 330, 220),
      ImageVariant('c', 615, 410),
      ImageVariant('d', 800, 560),
      ImageVariant('e', 800, 1000),
    ], '');

    test('picks smallest landscape rendition that covers the slot', () {
      expect(img.pick(300, aspect: 1.5).url, 'b');
      expect(img.pick(600, aspect: 1.5).url, 'c');
    });

    test('never upscales below a small thumbnail when larger exists', () {
      expect(img.pick(1200, aspect: 1.5).url, 'd');
    });

    test('prefers square crop for square slot', () {
      expect(img.pick(140, aspect: 1).url, 'a');
    });
  });

  test('Post.fromWp parses embedded media and GMT date', () {
    final p = Post.fromWp({
      'id': 1,
      'date': '2026-11-23T08:33:27',
      'date_gmt': '2026-11-23T13:33:27',
      'link': 'https://potomac24.com/x/',
      'title': {'rendered': 'DC Chamber&#8217;s Day'},
      'excerpt': {'rendered': '<p>Hi</p>'},
      'content': {'rendered': '<p>Body</p>'},
      'categories': [132, 182],
      '_embedded': {
        'wp:featuredmedia': [
          {
            'alt_text': '',
            'media_details': {
              'sizes': {
                'thumbnail': {
                  'source_url': 't.jpg',
                  'width': 150,
                  'height': 150,
                },
                'big': {'source_url': 'b.jpg', 'width': 800, 'height': 560},
              },
            },
          },
        ],
      },
    });
    expect(p.title, 'DC Chamber’s Day');
    expect(p.date.isUtc, isTrue);
    expect(p.date.hour, 13);
    expect(p.image!.variants.first.url, 't.jpg');
    expect(Post.fromJson(p.toJson()).image!.variants.length, 2);
  });
}
