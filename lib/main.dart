import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/converter/presentation/home_page.dart';
import 'l10n/generated/app_localizations.dart';

void main() => runApp(const DocuOfflineApp());

class DocuOfflineApp extends StatefulWidget {
  const DocuOfflineApp({super.key});

  @override
  State<DocuOfflineApp> createState() => _DocuOfflineAppState();
}

class _DocuOfflineAppState extends State<DocuOfflineApp> {
  Locale _locale = const Locale('en');

  void _setLocale(Locale locale) {
    setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    final platform = AppTheme.currentTargetPlatform();
    return MaterialApp(
      title: 'DocuOffline',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.forPlatform(
        platform: platform,
        brightness: Brightness.light,
      ),
      darkTheme: AppTheme.forPlatform(
        platform: platform,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: HomePage(onLocaleChanged: _setLocale),
    );
  }
}
