import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import '../lib/expression_evaluator.dart';

void main() {
  group('basic arithmetic', () {
    test('adds, subtracts, multiplies, divides', () {
      expect(ExpressionEvaluator.evaluate('7+8'), 15);
      expect(ExpressionEvaluator.evaluate('10-4'), 6);
      expect(ExpressionEvaluator.evaluate('6*7'), 42);
      expect(ExpressionEvaluator.evaluate('20/4'), 5);
    });

    test('respects operator precedence', () {
      expect(ExpressionEvaluator.evaluate('2+3*4'), 14);
      expect(ExpressionEvaluator.evaluate('(2+3)*4'), 20);
      expect(ExpressionEvaluator.evaluate('10-2*3'), 4);
    });

    test('accepts display symbols × ÷ −', () {
      expect(ExpressionEvaluator.evaluate('6×7'), 42);
      expect(ExpressionEvaluator.evaluate('20÷4'), 5);
      expect(ExpressionEvaluator.evaluate('10−4'), 6);
    });

    test('handles decimals and unary minus', () {
      expect(ExpressionEvaluator.evaluate('1.5+2.25'), 3.75);
      expect(ExpressionEvaluator.evaluate('-5+3'), -2);
      expect(ExpressionEvaluator.evaluate('5×-3'), -15);
      expect(ExpressionEvaluator.evaluate('.5*2'), 1);
    });

    test('implicit multiplication', () {
      expect(ExpressionEvaluator.evaluate('2(3+4)'), 14);
      expect(ExpressionEvaluator.evaluate('(1+2)(3+4)'), 21);
      expect(ExpressionEvaluator.evaluate('2π'), closeTo(2 * math.pi, 1e-12));
    });
  });

  group('scientific operations', () {
    test('powers are right-associative', () {
      expect(ExpressionEvaluator.evaluate('2^3'), 8);
      expect(ExpressionEvaluator.evaluate('2^3^2'), 512);
      expect(ExpressionEvaluator.evaluate('2^-2'), 0.25);
      expect(ExpressionEvaluator.evaluate('9^0.5'), 3);
    });

    test('percent and factorial are postfix', () {
      expect(ExpressionEvaluator.evaluate('50%'), 0.5);
      expect(ExpressionEvaluator.evaluate('200×10%'), 20);
      expect(ExpressionEvaluator.evaluate('5!'), 120);
      expect(ExpressionEvaluator.evaluate('0!'), 1);
    });

    test('sqrt, log and ln', () {
      expect(ExpressionEvaluator.evaluate('sqrt(16)'), 4);
      expect(ExpressionEvaluator.evaluate('√(9)'), 3);
      expect(ExpressionEvaluator.evaluate('log(1000)'), closeTo(3, 1e-12));
      expect(ExpressionEvaluator.evaluate('ln(e)'), closeTo(1, 1e-12));
    });

    test('trigonometry in degrees by default', () {
      expect(ExpressionEvaluator.evaluate('sin(30)'), closeTo(0.5, 1e-12));
      expect(ExpressionEvaluator.evaluate('cos(60)'), closeTo(0.5, 1e-12));
      expect(ExpressionEvaluator.evaluate('tan(45)'), closeTo(1, 1e-12));
    });

    test('trigonometry in radians when requested', () {
      expect(
        ExpressionEvaluator.evaluate('sin(π/2)', degrees: false),
        closeTo(1, 1e-12),
      );
    });

    test('constants pi and e', () {
      expect(ExpressionEvaluator.evaluate('pi'), closeTo(math.pi, 1e-15));
      expect(ExpressionEvaluator.evaluate('e'), closeTo(math.e, 1e-15));
    });
  });

  group('errors', () {
    test('division by zero throws a readable error', () {
      expect(
        () => ExpressionEvaluator.evaluate('5/0'),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('divide by zero'),
          ),
        ),
      );
    });

    test('domain errors throw', () {
      expect(() => ExpressionEvaluator.evaluate('sqrt(-1)'),
          throwsFormatException);
      expect(
          () => ExpressionEvaluator.evaluate('log(0)'), throwsFormatException);
      expect(
          () => ExpressionEvaluator.evaluate('ln(-2)'), throwsFormatException);
      expect(
          () => ExpressionEvaluator.evaluate('tan(90)'), throwsFormatException);
      expect(() => ExpressionEvaluator.evaluate('(-1)!'),
          throwsFormatException);
      expect(
          () => ExpressionEvaluator.evaluate('2.5!'), throwsFormatException);
    });

    test('malformed expressions throw', () {
      expect(() => ExpressionEvaluator.evaluate(''), throwsFormatException);
      expect(() => ExpressionEvaluator.evaluate('5+'), throwsFormatException);
      expect(() => ExpressionEvaluator.evaluate('(2+3'), throwsFormatException);
      expect(() => ExpressionEvaluator.evaluate('2++'), throwsFormatException);
      expect(() => ExpressionEvaluator.evaluate('hello'),
          throwsFormatException);
      expect(() => ExpressionEvaluator.evaluate('5@3'), throwsFormatException);
    });
  });

  group('formatResult', () {
    test('trims floating point noise', () {
      expect(ExpressionEvaluator.formatResult(0.1 + 0.2), '0.3');
      expect(ExpressionEvaluator.formatResult(15), '15');
      expect(ExpressionEvaluator.formatResult(-2.5), '-2.5');
      expect(ExpressionEvaluator.formatResult(1 / 3), '0.333333333333');
    });

    test('uses scientific notation for extreme magnitudes', () {
      expect(ExpressionEvaluator.formatResult(1.5e16), '1.5e16');
      expect(ExpressionEvaluator.formatResult(0), '0');
    });
  });
}
