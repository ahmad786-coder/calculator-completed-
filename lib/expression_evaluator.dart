import 'dart:math' as math;

/// Safe arithmetic expression evaluator.
///
/// A hand-written tokenizer + recursive-descent parser. There is no
/// `eval`-style execution anywhere: the input string is only ever
/// interpreted as numbers, the operators below, parentheses, the
/// constants pi/e and a fixed set of functions.
///
/// Supported syntax
/// ----------------
/// * Numbers: `12`, `3.14`, `.5`, `1e3` (scientific notation)
/// * Binary operators: `+  -  *  /  ^` (power, right-associative)
/// * Display aliases: `×` `÷` `−` (minus sign) are accepted too
/// * Postfix operators: `!` factorial, `%` percent (`50%` == `0.5`)
/// * Parentheses: `(2 + 3) * 4`
/// * Implicit multiplication: `2(3 + 4)`, `2pi`, `(1 + 2)(3 + 4)`
/// * Constants: `pi`, `π`, `e`
/// * Functions: `sin cos tan log ln sqrt` and `√(...)`
///   (`log` is base 10, `ln` is natural log)
///
/// Trigonometry uses degrees by default (calculator convention);
/// pass `degrees: false` for radians.
///
/// Every failure throws a [FormatException] with a human-readable
/// message, so the UI can show it directly.
class ExpressionEvaluator {
  ExpressionEvaluator._();

  /// Evaluates [expression] and returns the numeric result.
  ///
  /// Throws [FormatException] for malformed input, division by zero,
  /// domain errors (e.g. `sqrt(-1)`, `log(0)`) and non-finite results.
  static double evaluate(String expression, {bool degrees = true}) {
    final parser = _Parser(_tokenize(expression), degrees: degrees);
    final value = parser.parseExpression();
    parser.expectEnd();
    if (value.isNaN || value.isInfinite) {
      throw const FormatException('Result is not a finite number');
    }
    return value;
  }

  /// Formats [value] for display: trims trailing zeros, avoids
  /// `0.30000000000000004`-style noise and switches to scientific
  /// notation for very large / very small magnitudes.
  static String formatResult(double value) {
    if (value.isNaN || value.isInfinite) return 'Error';
    if (value == 0) return '0';
    final magnitude = value.abs();
    if (magnitude >= 1e15 || magnitude < 1e-9) {
      // e.g. 1.234568e+16 -> 1.234568e16
      var text = value.toStringAsExponential(6);
      text = text.replaceFirst(RegExp(r'\.?0+(?=e)'), '');
      return text.replaceFirst('e+', 'e');
    }
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    var text = value.toStringAsPrecision(12);
    if (text.contains('e')) {
      text = text.replaceFirst(RegExp(r'\.?0+(?=e)'), '');
      return text.replaceFirst('e+', 'e');
    }
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      text = text.replaceFirst(RegExp(r'\.$'), '');
    }
    return text;
  }
}

// ---------------------------------------------------------------------------
// Tokenizer
// ---------------------------------------------------------------------------

enum _TokenKind { number, identifier, symbol, end }

class _Token {
  const _Token(this.kind, this.text, [this.numberValue]);

  final _TokenKind kind;
  final String text;
  final double? numberValue;

  @override
  String toString() => text;
}

List<_Token> _tokenize(String input) {
  final tokens = <_Token>[];
  var i = 0;

  bool isDigit(String ch) => ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
  bool isLetter(String ch) =>
      (ch.codeUnitAt(0) >= 97 && ch.codeUnitAt(0) <= 122) ||
      (ch.codeUnitAt(0) >= 65 && ch.codeUnitAt(0) <= 90);

  while (i < input.length) {
    final ch = input[i];

    if (ch == ' ' || ch == '\t' || ch == '\n') {
      i++;
      continue;
    }

    // Numbers, including ".5" and scientific notation "1.5e-3".
    // A bare "e" is the constant, handled as an identifier below.
    if (isDigit(ch) || (ch == '.' && i + 1 < input.length && isDigit(input[i + 1]))) {
      final start = i;
      var seenDot = false;
      while (i < input.length && (isDigit(input[i]) || input[i] == '.')) {
        if (input[i] == '.') {
          if (seenDot) break;
          seenDot = true;
        }
        i++;
      }
      // Scientific notation only when digits follow the e/E.
      if (i < input.length && (input[i] == 'e' || input[i] == 'E')) {
        var j = i + 1;
        if (j < input.length && (input[j] == '+' || input[j] == '-')) j++;
        if (j < input.length && isDigit(input[j])) {
          i = j;
          while (i < input.length && isDigit(input[i])) {
            i++;
          }
        }
      }
      final text = input.substring(start, i);
      final value = double.tryParse(text);
      if (value == null) {
        throw FormatException('Invalid number "$text"');
      }
      tokens.add(_Token(_TokenKind.number, text, value));
      continue;
    }

    // Identifiers: sin, cos, tan, log, ln, sqrt, pi, e.
    if (isLetter(ch)) {
      final start = i;
      while (i < input.length && isLetter(input[i])) {
        i++;
      }
      tokens.add(
        _Token(_TokenKind.identifier, input.substring(start, i).toLowerCase()),
      );
      continue;
    }

    // Single-character symbols, normalising display aliases.
    switch (ch) {
      case '+':
      case '-':
      case '*':
      case '/':
      case '^':
      case '%':
      case '!':
      case '(':
      case ')':
        tokens.add(_Token(_TokenKind.symbol, ch));
        i++;
      case '×': // multiplication sign
        tokens.add(const _Token(_TokenKind.symbol, '*'));
        i++;
      case '÷': // division sign
        tokens.add(const _Token(_TokenKind.symbol, '/'));
        i++;
      case '−': // minus sign U+2212
      case '–': // en dash, just in case
        tokens.add(const _Token(_TokenKind.symbol, '-'));
        i++;
      case 'π':
        tokens.add(const _Token(_TokenKind.identifier, 'pi'));
        i++;
      case '√':
        tokens.add(const _Token(_TokenKind.identifier, 'sqrt'));
        i++;
      default:
        throw FormatException('Unexpected character "$ch"');
    }
  }

  tokens.add(const _Token(_TokenKind.end, ''));
  return tokens;
}

// ---------------------------------------------------------------------------
// Parser (recursive descent)
//
//   expression := term (('+' | '-') term)*
//   term       := unary (('*' | '/') unary | unary)*   // implicit multiply
//   unary      := ('-' | '+') unary | power
//   power      := postfix ('^' unary)?                 // right-associative
//   postfix    := primary ('!' | '%')*
//   primary    := number | constant | function '(' expression ')'
//               | '(' expression ')'
// ---------------------------------------------------------------------------

class _Parser {
  _Parser(this._tokens, {required this.degrees});

  final List<_Token> _tokens;
  final bool degrees;
  int _pos = 0;

  _Token get _current => _tokens[_pos];

  bool _matchSymbol(String symbol) {
    if (_current.kind == _TokenKind.symbol && _current.text == symbol) {
      _pos++;
      return true;
    }
    return false;
  }

  void _expectSymbol(String symbol) {
    if (!_matchSymbol(symbol)) {
      throw FormatException('Expected "$symbol"');
    }
  }

  void expectEnd() {
    if (_current.kind != _TokenKind.end) {
      throw FormatException('Unexpected "${_current.text}"');
    }
  }

  double parseExpression() {
    var value = _parseTerm();
    while (true) {
      if (_matchSymbol('+')) {
        value += _parseTerm();
      } else if (_matchSymbol('-')) {
        value -= _parseTerm();
      } else {
        return value;
      }
    }
  }

  double _parseTerm() {
    var value = _parseUnary();
    while (true) {
      if (_matchSymbol('*')) {
        value *= _parseUnary();
      } else if (_matchSymbol('/')) {
        final divisor = _parseUnary();
        if (divisor == 0) {
          throw const FormatException('Cannot divide by zero');
        }
        value /= divisor;
      } else if (_startsPrimary()) {
        // Implicit multiplication: 2(3+4), 2pi, (1+2)(3+4), 3sin(30)
        value *= _parseUnary();
      } else {
        return value;
      }
    }
  }

  bool _startsPrimary() {
    return _current.kind == _TokenKind.number ||
        _current.kind == _TokenKind.identifier ||
        (_current.kind == _TokenKind.symbol && _current.text == '(');
  }

  double _parseUnary() {
    if (_matchSymbol('-')) return -_parseUnary();
    if (_matchSymbol('+')) return _parseUnary();
    return _parsePower();
  }

  double _parsePower() {
    final base = _parsePostfix();
    if (_matchSymbol('^')) {
      // Exponent is a unary so 2^-3 works and ^ stays right-associative.
      final exponent = _parseUnary();
      final result = math.pow(base, exponent).toDouble();
      if (result.isNaN) {
        throw const FormatException('Invalid power operation');
      }
      return result;
    }
    return base;
  }

  double _parsePostfix() {
    var value = _parsePrimary();
    while (true) {
      if (_matchSymbol('!')) {
        value = _factorial(value);
      } else if (_matchSymbol('%')) {
        value = value / 100;
      } else {
        return value;
      }
    }
  }

  double _parsePrimary() {
    final token = _current;

    if (token.kind == _TokenKind.number) {
      _pos++;
      return token.numberValue!;
    }

    if (token.kind == _TokenKind.identifier) {
      _pos++;
      switch (token.text) {
        case 'pi':
          return math.pi;
        case 'e':
          return math.e;
        case 'sin':
        case 'cos':
        case 'tan':
        case 'log':
        case 'ln':
        case 'sqrt':
          _expectSymbol('(');
          final argument = parseExpression();
          _expectSymbol(')');
          return _applyFunction(token.text, argument);
        default:
          throw FormatException('Unknown function "${token.text}"');
      }
    }

    if (_matchSymbol('(')) {
      final value = parseExpression();
      _expectSymbol(')');
      return value;
    }

    if (token.kind == _TokenKind.end) {
      throw const FormatException('Incomplete expression');
    }
    throw FormatException('Unexpected "${token.text}"');
  }

  double _applyFunction(String name, double argument) {
    switch (name) {
      case 'sin':
        return math.sin(_toRadians(argument));
      case 'cos':
        return math.cos(_toRadians(argument));
      case 'tan':
        if (degrees) {
          // tan is undefined at 90 + 180k degrees.
          final normalised = ((argument % 180) + 180) % 180;
          if ((normalised - 90).abs() < 1e-12) {
            throw const FormatException('tan is undefined for this angle');
          }
        }
        return math.tan(_toRadians(argument));
      case 'log':
        if (argument <= 0) {
          throw const FormatException('log needs a positive number');
        }
        return math.log(argument) / math.ln10;
      case 'ln':
        if (argument <= 0) {
          throw const FormatException('ln needs a positive number');
        }
        return math.log(argument);
      case 'sqrt':
        if (argument < 0) {
          throw const FormatException('Cannot take sqrt of a negative number');
        }
        return math.sqrt(argument);
      default:
        throw FormatException('Unknown function "$name"');
    }
  }

  double _toRadians(double angle) => degrees ? angle * math.pi / 180 : angle;

  double _factorial(double value) {
    if (value < 0 || value != value.roundToDouble()) {
      throw const FormatException('Factorial needs a whole number ≥ 0');
    }
    if (value > 170) {
      throw const FormatException('Factorial result is too large');
    }
    var result = 1.0;
    for (var n = 2; n <= value.toInt(); n++) {
      result *= n;
    }
    return result;
  }
}
