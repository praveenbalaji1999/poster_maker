import 'package:flutter/material.dart';

import 'screens/editor_screen.dart';

void main() {
  runApp(const PosterMakerApp());
}

/// Root widget: Material 3 app shell and [EditorScreen] as the home route.
class PosterMakerApp extends StatelessWidget {
  const PosterMakerApp({super.key});

  static const String _appTitle = 'Poster Maker Tamil Editor';

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1565C0),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: _appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          centerTitle: true,
          elevation: 0,
          scrolledUnderElevation: 1,
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSurface,
        ),
      ),
      home: const EditorScreen(),
    );
  }
}
