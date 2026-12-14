import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:potomac24/core/theme.dart';

/// The theme must only use the font families bundled in pubspec.yaml,
/// and every font file listed there must exist.
void main() {
  final pubspec = File('pubspec.yaml').readAsStringSync();

  test('every bundled font file exists', () {
    final assets = RegExp(
      r'asset:\s*(assets/fonts/\S+\.ttf)',
    ).allMatches(pubspec).map((m) => m.group(1)!).toList();
    expect(assets, isNotEmpty);
    for (final a in assets) {
      expect(File(a).existsSync(), isTrue, reason: '$a is missing');
    }
  });

  test('theme text styles use only bundled families', () {
    final bundled = RegExp(
      r'family:\s*(\S+)',
    ).allMatches(pubspec).map((m) => m.group(1)!).toSet();
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final t = theme.textTheme;
      for (final s in <TextStyle?>[
        t.displayLarge,
        t.displayMedium,
        t.displaySmall,
        t.headlineLarge,
        t.headlineMedium,
        t.headlineSmall,
        t.titleLarge,
        t.titleMedium,
        t.titleSmall,
        t.bodyLarge,
        t.bodyMedium,
        t.bodySmall,
        t.labelLarge,
        t.labelMedium,
        t.labelSmall,
      ]) {
        expect(bundled, contains(s?.fontFamily));
      }
    }
  });
}
