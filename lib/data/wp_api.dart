import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../core/html_text.dart';
import 'models.dart';

List<Post> _parsePosts(String body) {
  final list = jsonDecode(body) as List;
  return list.map((e) => Post.fromWp(e as Map<String, dynamic>)).toList();
}

/// Background isolate: parse, apply [exclude] and the size limit, and build
/// the cache JSON too, so the UI thread never encodes ~20 full articles.
(List<Post>, String) _parsePage((String, List<int>, int) args) {
  final (body, exclude, limit) = args;
  var posts = _parsePosts(body);
  if (exclude.isNotEmpty) {
    posts = posts.where((p) => !exclude.contains(p.id)).toList();
  }
  // When WordPress's default page size was used, honour a smaller request.
  if (posts.length > limit) posts = posts.sublist(0, limit);
  return (posts, jsonEncode([for (final p in posts) p.toJson()]));
}

class ApiException implements Exception {
  final String message;

  /// True when the server could not be reached at all (no network, timeout),
  /// false when it answered with an error.
  final bool offline;
  const ApiException(this.message, {this.offline = false});

  @override
  String toString() => message;
}

/// A WordPress category with its parent (0 = top level).
class WpCategory {
  final int id;
  final String name;
  final int parent;

  const WpCategory(this.id, this.name, this.parent);
}

/// Thin client over the public WordPress REST API.
///
/// IMPORTANT: the site's firewall (Imunify360) answers HTTP 403 to any request
/// with 4 or more query parameters — even harmless ones like `?a=1&b=1&c=1&d=1`.
/// Every request here therefore sends at most [_maxParams] parameters:
///  * `_fields` is not used (responses are larger, but allowed),
///  * sub-categories are sent as one `categories=1,2,3` list instead of
///    `categories[terms]` + `categories[include_children]`,
///  * `exclude` is applied on the device,
///  * `per_page` is only sent when it still fits; otherwise WordPress's
///    default of 10 per page is used. One-shot fetches ([singlePage]) never
///    ask for page 2, so they can always spend the spare slot on `per_page`.
class WpApi {
  WpApi({http.Client? client, this.expandCategory})
    : _client = client ?? http.Client();

  final http.Client _client;

  /// Resolves a category to itself plus all of its sub-categories.
  final Future<List<int>> Function(int id)? expandCategory;

  static const _timeout = Duration(seconds: 15);
  static const _maxParams = 3;

  Future<PostPage> posts({
    int page = 1,
    int perPage = AppConfig.pageSize,
    int? category,
    String? search,
    List<int> exclude = const [],
    bool singlePage = false,
  }) async {
    final q = <String, String>{'_embed': 'wp:featuredmedia'};
    if (category != null) {
      final ids = await expandCategory?.call(category) ?? [category];
      q['categories'] = ids.join(',');
    }
    if (search != null && search.trim().isNotEmpty) q['search'] = search.trim();

    // A paginated feed must use the same page size on every page, so
    // `per_page` is only sent if there is still room for `page` alongside it.
    // A one-shot fetch only needs room for `per_page` itself. `exclude` is
    // applied on the device, so ask for enough extra posts to cover it.
    assert(!singlePage || page == 1, 'singlePage fetches never paginate');
    final canSetPerPage = q.length + (singlePage ? 1 : 2) <= _maxParams;
    if (canSetPerPage) {
      q['per_page'] = '${(perPage + exclude.length).clamp(1, 100)}';
    }
    if (page > 1) q['page'] = '$page';
    assert(
      q.length <= _maxParams,
      'Too many query params for the site firewall: $q',
    );

    final res = await _get('/posts', q);
    // WordPress returns 400 rest_post_invalid_page_number past the last page.
    if (res.statusCode == 400 && page > 1) return const PostPage([], 0);
    _check(res);
    final total = int.tryParse(res.headers['x-wp-totalpages'] ?? '') ?? 1;
    // JSON decode, model mapping and cache encoding run in a background isolate.
    final (posts, cacheJson) = await compute(_parsePage, (
      res.body,
      exclude,
      perPage,
    ));
    return PostPage(posts, total, cacheJson: cacheJson);
  }

  /// The post with this URL slug, or null if there is none.
  Future<Post?> postBySlug(String slug) async {
    final res = await _get('/posts', {
      '_embed': 'wp:featuredmedia',
      'slug': slug,
    });
    _check(res);
    final posts = await compute(_parsePosts, res.body);
    return posts.isEmpty ? null : posts.first;
  }

  /// All categories with their parents (used for section labels and
  /// for including sub-sections in a section feed).
  Future<List<WpCategory>> categories() async {
    final res = await _get('/categories', {
      'per_page': '100',
      '_fields': 'id,name,parent',
    });
    _check(res);
    final list = jsonDecode(res.body) as List;
    return [
      for (final c in list.cast<Map<String, dynamic>>())
        WpCategory(
          c['id'] as int,
          HtmlText.plain(c['name'] as String),
          (c['parent'] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  Future<http.Response> _get(String path, Map<String, String> query) async {
    final uri = Uri.parse(
      '${AppConfig.apiBase}$path',
    ).replace(queryParameters: query);
    try {
      return await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);
    } catch (_) {
      throw const ApiException(
        'No connection. Check your internet and try again.',
        offline: true,
      );
    }
  }

  void _check(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Server error (${res.statusCode}). Please try again.');
    }
  }
}
