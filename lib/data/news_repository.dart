import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/config.dart';
import 'cache_store.dart';
import 'category_seed.dart';
import 'models.dart';
import 'wp_api.dart';

/// Shared services, created once in main().
class Services {
  Services._();

  static final categories = CategoryNames();
  static final api = WpApi(expandCategory: (id) => categories.withChildren(id));
  static final feeds = <String, FeedController>{};

  /// One controller per feed key, kept alive across tab switches.
  ///
  /// [paginated] = false for fixed-size feeds that never load page 2
  /// (lead carousel, Editor's Picks): they then download only [perPage] posts.
  static FeedController feed({
    int? category,
    int perPage = AppConfig.pageSize,
    bool paginated = true,
  }) {
    final key = 'feed_${category ?? 'latest'}_$perPage';
    return feeds.putIfAbsent(
      key,
      () => FeedController(
        cacheKey: key,
        category: category,
        perPage: perPage,
        paginated: paginated,
      ),
    );
  }
}

/// Category id → name and parent, cached on disk, with built-in fallback names.
class CategoryNames extends ChangeNotifier {
  /// Starts from the bundled tree (category_seed.dart), so the first launch
  /// needn't wait for /categories; the cached and live lists replace it.
  final Map<int, String> _names = {
    for (final e in kCategorySeed.entries) e.key: e.value.$1,
    for (final s in kSections) s.id: s.name,
  };
  final Map<int, int> _parents = {
    for (final e in kCategorySeed.entries) e.key: e.value.$2,
  };
  final _ready = Completer<void>();

  String? nameFor(Post post) {
    for (final id in post.categories) {
      if (AppConfig.hiddenCategoryIds.contains(id)) continue;
      final n = _names[id];
      if (n != null) return n;
    }
    return null;
  }

  Future<void> load() async {
    final cached = await CacheStore.instance.read('categories');
    if (cached is Map) {
      cached.forEach((k, v) => _names[int.parse(k as String)] = v as String);
      notifyListeners();
    }
    final cachedParents = await CacheStore.instance.read('category_parents');
    if (cachedParents is Map && cachedParents.isNotEmpty) {
      cachedParents.forEach(
        (k, v) => _parents[int.parse(k as String)] = v as int,
      );
      _markReady(); // cached tree is good enough to start loading feeds
    }
    try {
      final fresh = await Services.api.categories();
      _names.addAll({for (final c in fresh) c.id: c.name});
      _parents
        ..clear()
        ..addAll({for (final c in fresh) c.id: c.parent});
      notifyListeners();
      await CacheStore.instance.write('categories', {
        for (final c in fresh) '${c.id}': c.name,
      });
      await CacheStore.instance.write('category_parents', {
        for (final c in fresh) '${c.id}': c.parent,
      });
    } catch (_) {
      /* fallback names are fine */
    } finally {
      _markReady();
    }
  }

  void _markReady() {
    if (!_ready.isCompleted) _ready.complete();
  }

  /// The browsable section a post belongs to: the first of its categories
  /// that is a section, or has a section above it in the category tree.
  Section? sectionFor(Post post) {
    final byId = {for (final s in kSections) s.id: s};
    for (final id in post.categories) {
      if (AppConfig.hiddenCategoryIds.contains(id)) continue;
      var c = id;
      for (var depth = 0; depth < 10 && c != 0; depth++) {
        final s = byId[c];
        if (s != null) return s;
        c = _parents[c] ?? 0;
      }
    }
    return null;
  }

  /// [id] followed by every category below it, like WordPress's
  /// `include_children`. Waits briefly for the category tree on first launch.
  Future<List<int>> withChildren(int id) async {
    // Only wait if there's no tree at all (never true with the bundled seed).
    if (_parents.isEmpty) {
      await _ready.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    }
    final children = <int, List<int>>{};
    _parents.forEach((c, p) {
      if (p != 0) children.putIfAbsent(p, () => []).add(c);
    });
    final out = <int>[id];
    for (var i = 0; i < out.length && out.length < 60; i++) {
      for (final c in children[out[i]] ?? const <int>[]) {
        if (!out.contains(c)) out.add(c);
      }
    }
    return out;
  }
}

enum FeedStatus { idle, loading, ready, error }

/// Paginated, cache-first feed.
///
/// 1. Shows the last saved first page from disk immediately (instant start,
///    works offline).
/// 2. Fetches fresh page 1 in the background and swaps it in.
/// 3. Loads more pages on demand (infinite scroll).
class FeedController extends ChangeNotifier {
  FeedController({
    required this.cacheKey,
    this.category,
    this.search,
    this.perPage = AppConfig.pageSize,
    this.persist = true,
    this.paginated = true,
  });

  final String cacheKey;
  final int? category;
  final String? search;
  final int perPage;
  final bool persist;
  final bool paginated;

  final List<Post> items = [];
  FeedStatus status = FeedStatus.idle;
  String? error;
  bool loadingMore = false;

  /// The last attempt to load the next page failed. Infinite scroll stops
  /// retrying on its own until [retryLoadMore] (or a refresh) is called.
  bool loadMoreError = false;
  bool showingCache = false;

  /// When the cached items on screen were saved (set while [showingCache]).
  DateTime? cachedAt;

  /// The last refresh failed because the network was unreachable
  /// (as opposed to the server answering with an error).
  bool offline = false;
  bool _disposed = false;
  int _page = 0;
  int _totalPages = 1;
  bool _started = false;

  bool get hasMore => paginated && _page < _totalPages;
  bool get isEmpty => items.isEmpty;

  /// Safe to call many times; only the first call starts loading.
  void ensureStarted() {
    if (_started) return;
    _started = true;
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    status = FeedStatus.loading;
    notifyListeners();
    if (persist) {
      final cached = await CacheStore.instance.read(cacheKey);
      if (cached is List && items.isEmpty) {
        items.addAll(
          cached.map((e) => Post.fromJson(e as Map<String, dynamic>)),
        );
        showingCache = true;
        cachedAt = await CacheStore.instance.savedAt(cacheKey);
        status = FeedStatus.ready;
        notifyListeners();
      }
    }
    await refresh();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    // Requests can finish after the owner disposed this controller
    // (e.g. search replaced by a newer query).
    if (!_disposed) super.notifyListeners();
  }

  /// Reloads page 1. Returns false if it failed; [error] then says why.
  Future<bool> refresh() async {
    try {
      final page = await Services.api.posts(
        page: 1,
        perPage: perPage,
        category: category,
        search: search,
        singlePage: !paginated,
      );
      items
        ..clear()
        ..addAll(page.posts);
      _page = 1;
      _totalPages = page.totalPages;
      showingCache = false;
      cachedAt = null;
      offline = false;
      loadMoreError = false;
      error = null;
      status = FeedStatus.ready;
      notifyListeners();
      if (persist) {
        final raw = page.cacheJson;
        if (raw != null) {
          await CacheStore.instance.writeRaw(cacheKey, raw);
        } else {
          await CacheStore.instance.write(
            cacheKey,
            page.posts.map((p) => p.toJson()).toList(),
          );
        }
      }
      return true;
    } catch (e) {
      error = e.toString();
      offline = e is ApiException && e.offline;
      // Keep showing cached items if we have them.
      status = items.isEmpty ? FeedStatus.error : FeedStatus.ready;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadMore() async {
    if (loadingMore ||
        loadMoreError ||
        !hasMore ||
        status != FeedStatus.ready ||
        showingCache) {
      return;
    }
    loadingMore = true;
    notifyListeners();
    try {
      final page = await Services.api.posts(
        page: _page + 1,
        perPage: perPage,
        category: category,
        search: search,
      );
      final seen = items.map((p) => p.id).toSet();
      items.addAll(page.posts.where((p) => seen.add(p.id)));
      _page += 1;
      if (page.posts.isEmpty) _totalPages = _page;
    } catch (_) {
      loadMoreError = true;
    } finally {
      loadingMore = false;
      notifyListeners();
    }
  }

  /// User tapped "Tap to retry" under the list.
  Future<void> retryLoadMore() {
    loadMoreError = false;
    return loadMore();
  }
}
