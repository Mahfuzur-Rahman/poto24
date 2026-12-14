import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Brand palette (sampled from the Potomac24 logo).
class Brand {
  Brand._();

  static const navy = Color(0xFF12305C);
  static const navyDeep = Color(0xFF0A1E3D);
  static const red = Color(0xFFE4252B);
  static const ink = Color(0xFF14171C);
  static const paper = Color(0xFFF7F7F5);
  static const night = Color(0xFF0E1116);
  static const nightCard = Color(0xFF171B22);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;

    final scheme = ColorScheme.fromSeed(seedColor: Brand.navy, brightness: b)
        .copyWith(
          primary: isDark ? const Color(0xFF9DB8E8) : Brand.navy,
          onPrimary: isDark ? Brand.navyDeep : Colors.white,
          secondary: Brand.red,
          onSecondary: Colors.white,
          surface: isDark ? Brand.night : Colors.white,
          onSurface: isDark ? const Color(0xFFE8EAED) : Brand.ink,
          surfaceContainerLowest: isDark ? Brand.night : Colors.white,
          surfaceContainerLow: isDark ? Brand.nightCard : Brand.paper,
          surfaceContainer: isDark
              ? const Color(0xFF1C2129)
              : const Color(0xFFF0F1F3),
          surfaceContainerHigh: isDark
              ? const Color(0xFF232933)
              : const Color(0xFFE8EAEE),
          outlineVariant: isDark
              ? const Color(0xFF2A303A)
              : const Color(0xFFE4E6EA),
        );

    // Headlines: editorial serif. Body/UI: clean sans.
    final base = isDark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;
    // Fonts are bundled in assets/fonts (see pubspec.yaml).
    final sans = base.apply(fontFamily: 'Inter');
    final serif = base.apply(fontFamily: 'SourceSerif4');

    final text = sans
        .copyWith(
          displaySmall: serif.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
          headlineMedium: serif.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.18,
            letterSpacing: -0.3,
          ),
          headlineSmall: serif.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -0.2,
          ),
          titleLarge: serif.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.22,
            letterSpacing: -0.1,
          ),
          titleMedium: serif.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.25,
            fontSize: 17,
          ),
          titleSmall: sans.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          bodyLarge: sans.bodyLarge?.copyWith(height: 1.55),
          bodyMedium: sans.bodyMedium?.copyWith(height: 1.45),
          labelSmall: sans.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        )
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    final overlay = isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        systemOverlayStyle: overlay.copyWith(
          statusBarColor: Colors.transparent,
        ),
        titleTextStyle: text.titleLarge,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: (isDark ? scheme.primary : Brand.navy).withValues(
          alpha: 0.12,
        ),
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelMedium?.copyWith(
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        tabAlignment: TabAlignment.start,
        labelColor: scheme.onSurface,
        unselectedLabelColor: scheme.onSurface.withValues(alpha: 0.55),
        labelStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.titleSmall,
        indicatorColor: Brand.red,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: scheme.outlineVariant,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // iOS keeps its native swipe-back transition (default).
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
