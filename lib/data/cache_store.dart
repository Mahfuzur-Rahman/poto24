import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small key → JSON store. Files on mobile/desktop, SharedPreferences on web.
class CacheStore {
  CacheStore._();
  static final instance = CacheStore._();

  Directory? _dir;
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    if (!kIsWeb) {
      final base = await getApplicationSupportDirectory();
      _dir = Directory('${base.path}/p24_cache');
      if (!_dir!.existsSync()) _dir!.createSync(recursive: true);
    }
  }

  String _safe(String key) => key.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  Future<Object?> read(String key) async {
    try {
      final String? raw;
      if (_dir != null) {
        final f = File('${_dir!.path}/${_safe(key)}.json');
        raw = await f.exists() ? await f.readAsString() : null;
      } else {
        raw = _prefs?.getString('cache_$key');
      }
      if (raw == null) return null;
      // Large payloads decode off the UI thread to keep scrolling smooth.
      return raw.length > 20000 ? compute(jsonDecode, raw) : jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  /// When [key] was last written, or null if it never was.
  Future<DateTime?> savedAt(String key) async {
    try {
      if (_dir != null) {
        final f = File('${_dir!.path}/${_safe(key)}.json');
        return await f.exists() ? await f.lastModified() : null;
      }
      final ms = _prefs?.getInt('cache_at_$key');
      return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String key, Object value) async {
    final String raw;
    try {
      raw = jsonEncode(value);
    } catch (_) {
      return;
    }
    await writeRaw(key, raw);
  }

  /// Stores [raw], which must already be valid JSON.
  Future<void> writeRaw(String key, String raw) async {
    try {
      if (_dir != null) {
        final f = File('${_dir!.path}/${_safe(key)}.json');
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(raw, flush: true);
        await tmp.rename(f.path);
      } else {
        await _prefs?.setString('cache_$key', raw);
        await _prefs?.setInt(
          'cache_at_$key',
          DateTime.now().millisecondsSinceEpoch,
        );
      }
    } catch (_) {
      // Cache is best-effort.
    }
  }
}
