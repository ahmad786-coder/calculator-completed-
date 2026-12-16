import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('calculates 7 + 8 = 15 with live preview', (tester) async {
    await tester.pumpWidget(const CalculatorApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('7'));
    await tester.pump();
    await tester.tap(find.text('+'));
    await tester.pump();
    await tester.tap(find.text('8'));
    await tester.pump();

    // Live preview shows the result before "=" is pressed.
    expect(find.text('= 15'), findsOneWidget);

    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    expect(find.text('15'), findsOneWidget);
  });

  testWidgets('AC clears the expression', (tester) async {
    await tester.pumpWidget(const CalculatorApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('9'));
    await tester.pump();
    await tester.tap(find.text('AC'));
    await tester.pump();

    // Display falls back to the placeholder zero.
    expect(find.text('0'), findsWidgets);
    expect(find.text('9'), findsOneWidget); // only the key remains
  });

  testWidgets('divide by zero shows an error instead of crashing',
      (tester) async {
    await tester.pumpWidget(const CalculatorApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('÷'));
    await tester.pump();
    await tester.tap(find.text('0'));
    await tester.pump();
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    expect(find.textContaining('divide by zero'), findsOneWidget);
  });

  testWidgets('theme toggle switches brightness', (tester) async {
    await tester.pumpWidget(const CalculatorApp());
    await tester.pumpAndSettle();

    MaterialApp app() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.dark);

    await tester.tap(find.byTooltip('Light theme'));
    await tester.pumpAndSettle();

    expect(app().themeMode, ThemeMode.light);
  });
}
