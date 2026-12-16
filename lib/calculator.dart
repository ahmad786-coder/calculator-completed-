import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';
import 'expression_evaluator.dart';
import 'history_store.dart';

/// The calculator screen: expression display with live result preview,
/// a standard keypad, an expandable scientific keypad, persisted
/// history and a dark/light theme toggle (owned by the app widget).
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

enum _ButtonKind { digit, operator, function, utility, equals }

class _CalcButton {
  const _CalcButton(this.label, this.kind, {this.insert, this.semantics});

  final String label;
  final _ButtonKind kind;

  /// Text inserted into the expression; defaults to [label].
  final String? insert;
  final String? semantics;

  String get insertText => insert ?? label;
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expression = '';
  String? _error;
  bool _justEvaluated = false;
  bool _scientificOpen = false;
  bool _degrees = true;
  List<HistoryEntry> _history = <HistoryEntry>[];

  static const List<_CalcButton> _standardButtons = <_CalcButton>[
    _CalcButton('AC', _ButtonKind.utility, semantics: 'All clear'),
    _CalcButton('⌫', _ButtonKind.utility, semantics: 'Backspace'),
    _CalcButton('%', _ButtonKind.operator, semantics: 'Percent'),
    _CalcButton('÷', _ButtonKind.operator, semantics: 'Divide'),
    _CalcButton('7', _ButtonKind.digit),
    _CalcButton('8', _ButtonKind.digit),
    _CalcButton('9', _ButtonKind.digit),
    _CalcButton('×', _ButtonKind.operator, semantics: 'Multiply'),
    _CalcButton('4', _ButtonKind.digit),
    _CalcButton('5', _ButtonKind.digit),
    _CalcButton('6', _ButtonKind.digit),
    _CalcButton('−', _ButtonKind.operator, insert: '-', semantics: 'Minus'),
    _CalcButton('1', _ButtonKind.digit),
    _CalcButton('2', _ButtonKind.digit),
    _CalcButton('3', _ButtonKind.digit),
    _CalcButton('+', _ButtonKind.operator, semantics: 'Plus'),
    _CalcButton('+/-', _ButtonKind.digit, semantics: 'Toggle sign'),
    _CalcButton('0', _ButtonKind.digit),
    _CalcButton('.', _ButtonKind.digit, semantics: 'Decimal point'),
    _CalcButton('=', _ButtonKind.equals, semantics: 'Equals'),
  ];

  List<_CalcButton> get _scientificButtons => <_CalcButton>[
        const _CalcButton('sin', _ButtonKind.function, insert: 'sin('),
        const _CalcButton('cos', _ButtonKind.function, insert: 'cos('),
        const _CalcButton('tan', _ButtonKind.function, insert: 'tan('),
        const _CalcButton('log', _ButtonKind.function, insert: 'log('),
        const _CalcButton('ln', _ButtonKind.function, insert: 'ln('),
        const _CalcButton('√', _ButtonKind.function,
            insert: '√(', semantics: 'Square root'),
        const _CalcButton('x²', _ButtonKind.function,
            insert: '^2', semantics: 'Square'),
        const _CalcButton('xʸ', _ButtonKind.function,
            insert: '^', semantics: 'Power'),
        const _CalcButton('π', _ButtonKind.function, semantics: 'Pi'),
        const _CalcButton('e', _ButtonKind.function,
            semantics: "Euler's number"),
        const _CalcButton('(', _ButtonKind.function,
            semantics: 'Open bracket'),
        const _CalcButton(')', _ButtonKind.function,
            semantics: 'Close bracket'),
        const _CalcButton('!', _ButtonKind.function, semantics: 'Factorial'),
        _CalcButton(_degrees ? 'DEG' : 'RAD', _ButtonKind.function,
            semantics: 'Toggle degrees or radians'),
        const _CalcButton('⌫', _ButtonKind.function, semantics: 'Backspace'),
      ];

  @override
  void initState() {
    super.initState();
    unawaited(_loadHistory());
  }

  Future<void> _loadHistory() async {
    final entries = await HistoryStore.loadHistory();
    if (!mounted) return;
    setState(() => _history = entries);
  }

  /// Live preview of the current expression, or null when there is
  /// nothing meaningful to preview yet (empty, a plain number, or an
  /// incomplete/invalid expression the user is still typing).
  String? get _preview {
    if (_expression.isEmpty || _justEvaluated || _error != null) return null;
    if (double.tryParse(_expression) != null) return null;
    try {
      final value =
          ExpressionEvaluator.evaluate(_expression, degrees: _degrees);
      return '= ${ExpressionEvaluator.formatResult(value)}';
    } on FormatException {
      return null;
    }
  }

  void _onButton(_CalcButton button) {
    unawaited(HapticFeedback.lightImpact());
    switch (button.label) {
      case 'AC':
        setState(() {
          _expression = '';
          _error = null;
          _justEvaluated = false;
        });
      case '⌫':
        _backspace();
      case '=':
        _evaluate();
      case '+/-':
        _toggleSign();
      case 'DEG':
      case 'RAD':
        setState(() => _degrees = !_degrees);
      default:
        _insert(button);
    }
  }

  void _insert(_CalcButton button) {
    setState(() {
      _error = null;
      final startsFresh = _justEvaluated &&
          (button.kind == _ButtonKind.digit ||
              button.kind == _ButtonKind.function);
      if (startsFresh) {
        _expression = '';
      }
      _justEvaluated = false;

      final text = button.insertText;

      // Avoid "1..2" inside a single number.
      if (text == '.') {
        final currentNumber =
            RegExp(r'[0-9.]*$').firstMatch(_expression)?.group(0) ?? '';
        if (currentNumber.contains('.')) return;
        if (currentNumber.isEmpty) {
          _expression = '${_expression}0.';
          return;
        }
      }

      // Replace a trailing binary operator instead of stacking "5+×".
      const operators = <String>{'+', '-', '×', '÷', '^'};
      if (operators.contains(text) &&
          _expression.isNotEmpty &&
          operators.contains(_expression[_expression.length - 1])) {
        // Allow a unary minus after × ÷ ^, e.g. "5×-3".
        if (!(text == '-' && _expression[_expression.length - 1] != '-')) {
          _expression =
              _expression.substring(0, _expression.length - 1) + text;
          return;
        }
      }

      _expression = _expression + text;
    });
  }

  void _backspace() {
    if (_expression.isEmpty) return;
    setState(() {
      _error = null;
      _justEvaluated = false;
      // Remove a whole function token ("sin(") in one tap.
      const functions = <String>['sin(', 'cos(', 'tan(', 'log(', 'ln(', '√('];
      for (final function in functions) {
        if (_expression.endsWith(function)) {
          _expression =
              _expression.substring(0, _expression.length - function.length);
          return;
        }
      }
      _expression = _expression.substring(0, _expression.length - 1);
    });
  }

  void _toggleSign() {
    setState(() {
      _error = null;
      _justEvaluated = false;
      if (_expression.isEmpty) {
        _expression = '-';
        return;
      }
      final match = RegExp(r'(\d+\.?\d*|\.\d+)$').firstMatch(_expression);
      if (match == null) {
        _expression = '-($_expression)';
        return;
      }
      final start = match.start;
      final before = _expression.substring(0, start);
      if (before.endsWith('-') &&
          (before.length == 1 ||
              '+-×÷^('.contains(before[before.length - 2]))) {
        // Already negated: remove the minus.
        _expression = before.substring(0, before.length - 1) + match.group(0)!;
      } else {
        _expression = '$before-${match.group(0)}';
      }
    });
  }

  void _evaluate() {
    if (_expression.isEmpty) return;
    try {
      final value =
          ExpressionEvaluator.evaluate(_expression, degrees: _degrees);
      final result = ExpressionEvaluator.formatResult(value);
      final entry = HistoryEntry(
        expression: _expression,
        result: result,
        createdAt: DateTime.now(),
      );
      setState(() {
        _history = <HistoryEntry>[entry, ..._history]
            .take(HistoryStore.maxEntries)
            .toList();
        _expression = result;
        _error = null;
        _justEvaluated = true;
      });
      unawaited(HistoryStore.saveHistory(_history));
    } on FormatException catch (error) {
      setState(() {
        _error = error.message;
        _justEvaluated = false;
      });
    }
  }

  Future<void> _showHistory() async {
    final palette = CalcPalette.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      'History',
                      style: TextStyle(
                        color: palette.displayText,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (_history.isNotEmpty)
                      TextButton.icon(
                        onPressed: () async {
                          await HistoryStore.clearHistory();
                          if (!mounted) return;
                          setState(() => _history = <HistoryEntry>[]);
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Clear'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_history.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'No calculations yet.\nFinished calculations will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.previewText, height: 1.5),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 400),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _history.length,
                      separatorBuilder: (context, index) =>
                          Divider(color: palette.divider, height: 1),
                      itemBuilder: (context, index) {
                        final entry = _history[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            entry.expression,
                            style: TextStyle(color: palette.previewText),
                          ),
                          subtitle: Text(
                            '= ${entry.result}',
                            style: TextStyle(
                              color: palette.displayText,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Icon(
                            Icons.north_west,
                            size: 16,
                            color: palette.previewText,
                          ),
                          onTap: () {
                            setState(() {
                              _expression = entry.expression;
                              _error = null;
                              _justEvaluated = false;
                            });
                            Navigator.of(sheetContext).pop();
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = CalcPalette.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Wide screens (tablet / landscape) always show the
            // scientific pad beside the standard pad.
            final wide = constraints.maxWidth >= 720;
            final showScientific = wide || _scientificOpen;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    children: <Widget>[
                      _buildTopBar(palette, wide: wide),
                      Expanded(child: _buildDisplay(palette)),
                      if (wide)
                        Expanded(
                          flex: 3,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Expanded(
                                flex: 3,
                                child: _buildKeypad(
                                  _scientificButtons,
                                  columns: 5,
                                  palette: palette,
                                  compact: true,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 4,
                                child: _buildKeypad(
                                  _standardButtons,
                                  columns: 4,
                                  palette: palette,
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...<Widget>[
                        if (showScientific) ...<Widget>[
                          SizedBox(
                            height: 168,
                            child: _buildKeypad(
                              _scientificButtons,
                              columns: 5,
                              palette: palette,
                              compact: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Expanded(
                          flex: 3,
                          child: _buildKeypad(
                            _standardButtons,
                            columns: 4,
                            palette: palette,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(CalcPalette palette, {required bool wide}) {
    return Row(
      children: <Widget>[
        Text(
          'Calculator',
          style: TextStyle(
            color: palette.displayText,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const Spacer(),
        if (!wide)
          IconButton(
            tooltip: _scientificOpen
                ? 'Hide scientific keys'
                : 'Show scientific keys',
            icon: Icon(
              Icons.functions,
              color: _scientificOpen
                  ? palette.operatorText
                  : palette.previewText,
            ),
            onPressed: () =>
                setState(() => _scientificOpen = !_scientificOpen),
          ),
        IconButton(
          tooltip: 'History',
          icon: Icon(Icons.history, color: palette.previewText),
          onPressed: _showHistory,
        ),
        IconButton(
          tooltip: widget.isDark ? 'Light theme' : 'Dark theme',
          icon: Icon(
            widget.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            color: palette.previewText,
          ),
          onPressed: widget.onToggleTheme,
        ),
      ],
    );
  }

  Widget _buildDisplay(CalcPalette palette) {
    final preview = _preview;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      alignment: Alignment.bottomRight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Text(
              _expression.isEmpty ? '0' : _expression,
              maxLines: 1,
              style: TextStyle(
                color: _expression.isEmpty
                    ? palette.previewText
                    : palette.displayText,
                fontSize: _expression.length > 14 ? 36 : 52,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 28,
            child: Text(
              _error ?? preview ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _error != null
                    ? palette.errorText
                    : palette.previewText,
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeypad(
    List<_CalcButton> buttons, {
    required int columns,
    required CalcPalette palette,
    bool compact = false,
  }) {
    final rows = (buttons.length / columns).ceil();
    return Column(
      children: <Widget>[
        for (var row = 0; row < rows; row++) ...<Widget>[
          if (row > 0) SizedBox(height: compact ? 8 : 12),
          Expanded(
            child: Row(
              children: <Widget>[
                for (var col = 0; col < columns; col++) ...<Widget>[
                  if (col > 0) SizedBox(width: compact ? 8 : 12),
                  Expanded(
                    child: row * columns + col < buttons.length
                        ? _KeyButton(
                            button: buttons[row * columns + col],
                            palette: palette,
                            compact: compact,
                            onPressed: _onButton,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A single key with a press-scale animation as visual feedback
/// (paired with a light haptic tap in the screen's handler).
class _KeyButton extends StatefulWidget {
  const _KeyButton({
    required this.button,
    required this.palette,
    required this.compact,
    required this.onPressed,
  });

  final _CalcButton button;
  final CalcPalette palette;
  final bool compact;
  final ValueChanged<_CalcButton> onPressed;

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final (background, foreground) = switch (widget.button.kind) {
      _ButtonKind.digit => (palette.digitButton, palette.digitText),
      _ButtonKind.operator => (palette.operatorButton, palette.operatorText),
      _ButtonKind.function => (palette.functionButton, palette.functionText),
      _ButtonKind.utility => (palette.digitButton, palette.utilityText),
      _ButtonKind.equals => (palette.equalsButton, palette.equalsText),
    };

    return Semantics(
      button: true,
      label: widget.button.semantics ?? widget.button.label,
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(widget.compact ? 16 : 22),
          child: InkWell(
            borderRadius: BorderRadius.circular(widget.compact ? 16 : 22),
            onTap: () => widget.onPressed(widget.button),
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    widget.button.label,
                    style: TextStyle(
                      color: foreground,
                      fontSize: widget.compact ? 17 : 24,
                      fontWeight: widget.button.kind == _ButtonKind.digit
                          ? FontWeight.w500
                          : FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
