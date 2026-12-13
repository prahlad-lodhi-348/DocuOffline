import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/converter/presentation/home_page.dart';

void main() => runApp(const DocuOfflineApp());

class DocuOfflineApp extends StatelessWidget {
  const DocuOfflineApp({super.key});

  @override
  Widget build(BuildContext context) {
    final platform = AppTheme.currentTargetPlatform();
    return MaterialApp(
      title: 'DocuOffline',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forPlatform(
        platform: platform,
        brightness: Brightness.light,
      ),
      darkTheme: AppTheme.forPlatform(
        platform: platform,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}
