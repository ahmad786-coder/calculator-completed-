import 'package:flutter/material.dart';

/// Colour palette for the calculator.
///
/// Two hand-picked palettes (dark / light) instead of the default
/// Material seed colours, so the app has its own identity:
/// deep charcoal + warm amber in dark mode, warm paper + amber in
/// light mode.
class CalcPalette {
  const CalcPalette({
    required this.background,
    required this.displayText,
    required this.previewText,
    required this.digitButton,
    required this.digitText,
    required this.operatorButton,
    required this.operatorText,
    required this.functionButton,
    required this.functionText,
    required this.equalsButton,
    required this.equalsText,
    required this.utilityText,
    required this.errorText,
    required this.divider,
  });

  final Color background;
  final Color displayText;
  final Color previewText;
  final Color digitButton;
  final Color digitText;
  final Color operatorButton;
  final Color operatorText;
  final Color functionButton;
  final Color functionText;
  final Color equalsButton;
  final Color equalsText;

  /// AC / backspace accent.
  final Color utilityText;
  final Color errorText;
  final Color divider;

  static const CalcPalette dark = CalcPalette(
    background: Color(0xFF101216),
    displayText: Color(0xFFF5F2EA),
    previewText: Color(0xFF9BA1AD),
    digitButton: Color(0xFF1D2027),
    digitText: Color(0xFFF5F2EA),
    operatorButton: Color(0xFF2A2418),
    operatorText: Color(0xFFF2B544),
    functionButton: Color(0xFF171A20),
    functionText: Color(0xFFB9C0CC),
    equalsButton: Color(0xFFF2B544),
    equalsText: Color(0xFF1A1405),
    utilityText: Color(0xFFFF7A66),
    errorText: Color(0xFFFF7A66),
    divider: Color(0xFF262A33),
  );

  static const CalcPalette light = CalcPalette(
    background: Color(0xFFF4F1EA),
    displayText: Color(0xFF1C1E24),
    previewText: Color(0xFF6E7482),
    digitButton: Color(0xFFFFFFFF),
    digitText: Color(0xFF1C1E24),
    operatorButton: Color(0xFFFBEED3),
    operatorText: Color(0xFFB97A08),
    functionButton: Color(0xFFEAE5D9),
    functionText: Color(0xFF4A4F5C),
    equalsButton: Color(0xFFF2B544),
    equalsText: Color(0xFF1A1405),
    utilityText: Color(0xFFD6452F),
    errorText: Color(0xFFD6452F),
    divider: Color(0xFFDDD6C7),
  );

  static CalcPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}
