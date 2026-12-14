import 'package:flutter_test/flutter_test.dart';
import 'package:potomac24/data/models.dart';

Map<String, dynamic> _wp(int author, {String? authorName}) => {
  'id': 1,
  'date_gmt': '2026-12-01T10:00:00',
  'link': 'https://potomac24.com/x/',
  'title': {'rendered': 'T'},
  'excerpt': {'rendered': 'E'},
  'content': {'rendered': '<p>Body</p>'},
  'categories': [125],
  'author': author,
  'author_name': ?authorName,
};

void main() {
  test('known author id shows the website byline', () {
    expect(Post.fromWp(_wp(3)).byline, 'Staff Correspondent');
    expect(Post.fromWp(_wp(9)).byline, 'Fairfield, CT');
  });

  test('unknown author falls back to Potomac24 Staff', () {
    expect(Post.fromWp(_wp(999)).byline, 'Potomac24 Staff');
  });

  test('author_name REST field wins over the id map', () {
    expect(Post.fromWp(_wp(3, authorName: 'Jane Doe')).byline, 'Jane Doe');
  });

  test('byline survives the cache round-trip, old cache resolves by id', () {
    final p = Post.fromWp(_wp(3, authorName: 'Jane Doe'));
    expect(Post.fromJson(p.toJson()).byline, 'Jane Doe');
    final old = Post.fromWp(_wp(3)).toJson()..remove('an');
    expect(Post.fromJson(old).byline, 'Staff Correspondent');
    final older = Post.fromWp(_wp(3)).toJson()
      ..remove('an')
      ..remove('a');
    expect(Post.fromJson(older).byline, 'Potomac24 Staff');
  });
}
