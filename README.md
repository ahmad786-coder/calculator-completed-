# Calculator — Standard & Scientific

A complete calculator app built with Flutter: a clean standard keypad,
an expandable scientific keypad, live result preview, persistent
history and dark/light themes — with a hand-written, safe expression
parser (no `eval`-style execution anywhere).

## Features

### Standard calculator
- Digits, `+  −  ×  ÷`, decimal point, `+/-` sign toggle
- `%` percent (postfix: `50%` = `0.5`, `200 × 10%` = `20`)
- `AC` all-clear and `⌫` backspace (removes a whole `sin(` token in one tap)
- Smart input: a second decimal point in one number is ignored, tapping a
  new operator replaces the previous one, and `5 × -3` still works

### Scientific mode
- `sin`, `cos`, `tan` with a **DEG / RAD** toggle
- `log` (base 10), `ln` (natural log), `√` square root
- `x²` square, `xʸ` power (right-associative, so `2^3^2` = `512`)
- Constants `π` and `e`, parentheses, `!` factorial
- Implicit multiplication: `2(3+4)`, `2π`, `(1+2)(3+4)` all just work

### Experience
- **Live result preview** under the expression while you type
- **History** — every finished calculation is saved on-device
  (`shared_preferences`, latest 100), tap an entry to reuse it,
  or clear the whole list
- **Dark / light theme** toggle, remembered between launches
- Rounded keys with press-scale animation and light haptic feedback
- Friendly error messages instead of crashes
  (`Cannot divide by zero`, `Cannot take sqrt of a negative number`, …)
- Responsive: on wide screens / tablets the scientific pad sits beside
  the standard pad; on phones it expands above it via the `ƒx` button
- Accessible: every key carries a semantic label for screen readers

## Screenshots

> 📸 Screenshots coming soon — placeholder. Add images under
> `docs/screenshots/` (dark standard, dark scientific, light + history)
> and link them here, e.g. `![Dark mode](docs/screenshots/dark.png)`.

## Getting started

Prerequisites: [Flutter SDK](https://docs.flutter.dev/get-started/install)
3.19+ (Dart 3.3+).

```bash
git clone https://github.com/ahmad786-coder/calculator-completed-.git
cd calculator-completed-
flutter pub get
flutter run
```

Run the tests:

```bash
flutter test
```

Build a release APK:

```bash
flutter build apk --release
```

## Project structure

```
lib/
  main.dart                  App entry point, theme ownership + persistence
  calculator.dart            Calculator screen: display, keypads, history UI
  colors.dart                Dark / light colour palettes
  expression_evaluator.dart  Tokenizer + recursive-descent parser (pure Dart)
  history_store.dart         History + theme persistence (shared_preferences)
test/
  expression_evaluator_test.dart  Unit tests for the parser & formatter
  widget_test.dart                Widget tests (calculate, clear, error, theme)
```

The evaluator is deliberately pure Dart with no Flutter imports, so all
calculation logic is unit-testable without pumping widgets. It accepts
both ASCII (`*`, `/`, `pi`, `sqrt(...)`) and the display symbols the UI
inserts (`×`, `÷`, `−`, `π`, `√(...)`), respects operator precedence,
and throws `FormatException` with a human-readable message for division
by zero, domain errors and malformed input.

## Dependencies

| Package | Purpose |
|---|---|
| `shared_preferences` | Persisting history and theme choice |
| `cupertino_icons` | iOS-style icons (Flutter default) |

## Notes

- Trigonometry uses degrees by default (calculator convention);
  tap **DEG** in scientific mode to switch to radians.
- Results are formatted to avoid floating-point noise
  (`0.1 + 0.2` shows `0.3`) and switch to scientific notation for
  very large or very small magnitudes.
