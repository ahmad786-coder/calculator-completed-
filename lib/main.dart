import 'dart:async';

import 'package:flutter/material.dart';

import 'calculator.dart';
import 'colors.dart';
import 'history_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Restore the saved theme before the first frame so the app never
  // flashes the wrong colours on launch.
  final savedDarkMode = await HistoryStore.loadDarkMode();
  runApp(CalculatorApp(initialDarkMode: savedDarkMode ?? true));
}

/// Root widget. Owns the dark/light theme choice and persists it.
class CalculatorApp extends StatefulWidget {
  const CalculatorApp({super.key, this.initialDarkMode = true});

  final bool initialDarkMode;

  @override
  State<CalculatorApp> createState() => _CalculatorAppState();
}

class _CalculatorAppState extends State<CalculatorApp> {
  late bool _isDark = widget.initialDarkMode;

  void _toggleTheme() {
    setState(() => _isDark = !_isDark);
    unawaited(HistoryStore.saveDarkMode(_isDark));
  }

  ThemeData _theme(Brightness brightness) {
    final palette =
        brightness == Brightness.dark ? CalcPalette.dark : CalcPalette.light;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.equalsButton,
        brightness: brightness,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculator',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: CalculatorScreen(isDark: _isDark, onToggleTheme: _toggleTheme),
    );
  }
}
