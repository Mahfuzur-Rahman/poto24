import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cache_store.dart';
import 'models.dart';

/// Theme + reading preferences.
class Settings extends ChangeNotifier {
  Settings._();
  static final instance = Settings._();

  late SharedPreferences _prefs;
  ThemeMode themeMode = ThemeMode.system;
  double textScale = 1.0;

  static const minScale = 0.85;
  static const maxScale = 1.45;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    themeMode = ThemeMode.values[_prefs.getInt('themeMode') ?? 0];
    textScale = _prefs.getDouble('textScale') ?? 1.0;
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _prefs.setInt('themeMode', m.index);
    notifyListeners();
  }

  // --- Recent searches -------------------------------------------------

  static const _recentKey = 'recentSearches';
  static const _maxRecent = 8;
  List<String> get recentSearches =>
      _prefs.getStringList(_recentKey) ?? const [];
  DateTime? _lastRecentAt;

  /// Records a search. Search runs while the user types ("fund" → "funding"),
  /// so a query that extends or shortens the latest entry within a few
  /// seconds replaces it instead of adding a new one.
  void addRecentSearch(String query) {
    final q = query.trim();
    if (q.length < 2) return;
    final list = List<String>.of(recentSearches);
    final now = DateTime.now();
    final last = _lastRecentAt;
    if (list.isNotEmpty &&
        last != null &&
        now.difference(last) < const Duration(seconds: 8)) {
      final a = list.first.toLowerCase(), b = q.toLowerCase();
      if (a.startsWith(b) || b.startsWith(a)) list.removeAt(0);
    }
    list.removeWhere((e) => e.toLowerCase() == q.toLowerCase());
    list.insert(0, q);
    _lastRecentAt = now;
    _prefs.setStringList(_recentKey, list.take(_maxRecent).toList());
    notifyListeners();
  }

  void removeRecentSearch(String query) {
    _prefs.setStringList(
      _recentKey,
      recentSearches.where((e) => e != query).toList(),
    );
    notifyListeners();
  }

  void clearRecentSearches() {
    _prefs.remove(_recentKey);
    notifyListeners();
  }

  void setTextScale(double s) {
    textScale = s.clamp(minScale, maxScale);
    _prefs.setDouble('textScale', textScale);
    notifyListeners();
  }
}

/// Saved articles — full post stored, so they read offline.
///
/// Loaded after the first frame (see main.dart): decoding every saved
/// article must not delay app start. Toggles made before loading finishes
/// are merged in, and the file is only rewritten once loading is done.
class Bookmarks extends ChangeNotifier {
  Bookmarks._();
  static final instance = Bookmarks._();

  static const _key = 'bookmarks';
  final List<Post> items = [];
  final Set<int> _ids = {};
  final Set<int> _removedBeforeLoad = {};
  final _loaded = Completer<void>();

  bool contains(int id) => _ids.contains(id);

  Future<void> load() async {
    if (_loaded.isCompleted) return;
    try {
      final raw = await CacheStore.instance.read(_key);
      if (raw is List) {
        for (final e in raw) {
          final p = Post.fromJson(e as Map<String, dynamic>);
          if (_removedBeforeLoad.contains(p.id)) continue;
          if (_ids.add(p.id)) items.add(p);
        }
      }
    } finally {
      _loaded.complete();
      notifyListeners();
    }
  }

  /// Puts back a post removed by [toggle] or [clearAll] at its old position
  /// (for "Undo").
  void restore(Post post, int index) {
    if (_ids.contains(post.id)) return;
    _ids.add(post.id);
    _removedBeforeLoad.remove(post.id);
    items.insert(index.clamp(0, items.length), post);
    notifyListeners();
    _persist();
  }

  /// Removes every saved article; returns them (in order) for "Undo".
  List<Post> clearAll() {
    final removed = List<Post>.of(items);
    if (!_loaded.isCompleted) _removedBeforeLoad.addAll(_ids);
    items.clear();
    _ids.clear();
    notifyListeners();
    _persist();
    return removed;
  }

  void _persist() {
    // Never overwrite the file with a partial list.
    _loaded.future.then(
      (_) => CacheStore.instance.write(
        _key,
        items.map((p) => p.toJson()).toList(),
      ),
    );
  }

  /// Returns true if the post is now saved.
  bool toggle(Post post) {
    final saved = !_ids.contains(post.id);
    if (saved) {
      _ids.add(post.id);
      _removedBeforeLoad.remove(post.id);
      items.insert(0, post);
    } else {
      _ids.remove(post.id);
      if (!_loaded.isCompleted) _removedBeforeLoad.add(post.id);
      items.removeWhere((p) => p.id == post.id);
    }
    notifyListeners();
    _persist();
    return saved;
  }
}
