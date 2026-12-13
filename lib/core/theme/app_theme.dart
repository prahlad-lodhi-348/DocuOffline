import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

enum AppPlatformStyle { android, ios, macos }

AppPlatformStyle resolvePlatformStyle(TargetPlatform platform) {
  switch (platform) {
    case TargetPlatform.iOS:
      return AppPlatformStyle.ios;
    case TargetPlatform.macOS:
      return AppPlatformStyle.macos;
    case TargetPlatform.android:
    case TargetPlatform.fuchsia:
    case TargetPlatform.linux:
    case TargetPlatform.windows:
      return AppPlatformStyle.android;
  }
}

class AppTheme {
  static ThemeData forPlatform({
    required TargetPlatform platform,
    required Brightness brightness,
  }) {
    final style = resolvePlatformStyle(platform);
    final isDark = brightness == Brightness.dark;

    switch (style) {
      case AppPlatformStyle.ios:
        final scaffoldBg =
            isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
        final cardBg =
            isDark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);
        final border =
            isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA);
        const accent = Color(0xFF007AFF);
        final scheme = ColorScheme.fromSeed(
          seedColor: accent,
          brightness: brightness,
          surface: scaffoldBg,
        );
        return ThemeData(
          useMaterial3: true,
          platform: platform,
          colorScheme: scheme,
          scaffoldBackgroundColor: scaffoldBg,
          appBarTheme: AppBarTheme(
            backgroundColor: scaffoldBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
          ),
          cardTheme: CardTheme(
            color: cardBg,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: border),
            ),
          ),
        );

      case AppPlatformStyle.macos:
        final scaffoldBg =
            isDark ? const Color(0xFF18191D) : const Color(0xFFF5F5F7);
        final cardBg =
            isDark ? const Color(0xFF22242A) : const Color(0xFFFFFFFF);
        final border =
            isDark ? const Color(0xFF31343D) : const Color(0xFFDCDFE6);
        const accent = Color(0xFF0A66C2);
        final scheme = ColorScheme.fromSeed(
          seedColor: accent,
          brightness: brightness,
          surface: scaffoldBg,
        );
        return ThemeData(
          useMaterial3: true,
          platform: platform,
          colorScheme: scheme,
          scaffoldBackgroundColor: scaffoldBg,
          appBarTheme: AppBarTheme(
            backgroundColor: cardBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: false,
          ),
          cardTheme: CardTheme(
            color: cardBg,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: border),
            ),
          ),
        );

      case AppPlatformStyle.android:
        final scaffoldBg =
            isDark ? const Color(0xFF10141D) : const Color(0xFFF6F7FB);
        final cardBg =
            isDark ? const Color(0xFF171D2A) : const Color(0xFFFFFFFF);
        final border =
            isDark ? const Color(0xFF262F42) : const Color(0xFFE3E7F0);
        const accent = Color(0xFF2B4CE0);
        final scheme = ColorScheme.fromSeed(
          seedColor: accent,
          brightness: brightness,
          surface: scaffoldBg,
        );
        return ThemeData(
          useMaterial3: true,
          platform: platform,
          colorScheme: scheme,
          scaffoldBackgroundColor: scaffoldBg,
          appBarTheme: AppBarTheme(
            backgroundColor: scaffoldBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: false,
          ),
          cardTheme: CardTheme(
            color: cardBg,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: border),
            ),
          ),
        );
    }
  }

  /// Resolves the current platform cleanly in both runtime and widget tests.
  static TargetPlatform currentTargetPlatform() => defaultTargetPlatform;
}
