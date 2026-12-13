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
  static const _seedColor = Color(0xFF4F46E5);

  static ThemeData forPlatform({
    required TargetPlatform platform,
    required Brightness brightness,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      platform: platform,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: platform == TargetPlatform.iOS,
      ),
      cardTheme: CardTheme(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }

  static TargetPlatform currentTargetPlatform() => defaultTargetPlatform;
}
