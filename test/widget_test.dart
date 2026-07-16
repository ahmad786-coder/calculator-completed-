import 'package:flutter_test/flutter_test.dart';
import 'package:calculator/main.dart';

void main() {
  testWidgets('Calculator renders', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('AC'), findsOneWidget);
  });
}
