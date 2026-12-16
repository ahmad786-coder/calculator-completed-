import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One completed calculation kept in the history list.
class HistoryEntry {
  const HistoryEntry({
    required this.expression,
    required this.result,
    required this.createdAt,
  });

  final String expression;
  final String result;
  final DateTime createdAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'expression': expression,
        'result': result,
        'createdAt': createdAt.toIso8601String(),
      };

  static HistoryEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final expression = raw['expression'];
    final result = raw['result'];
    final createdAt = raw['createdAt'];
    if (expression is! String || result is! String) return null;
    return HistoryEntry(
      expression: expression,
      result: result,
      createdAt: createdAt is String
          ? (DateTime.tryParse(createdAt) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

/// Persists calculation history and the theme choice with
/// `shared_preferences`. History is capped so storage stays small.
class HistoryStore {
  HistoryStore._();

  static const String _historyKey = 'calc_history_v1';
  static const String _darkModeKey = 'calc_dark_mode_v1';
  static const int maxEntries = 100;

  static Future<List<HistoryEntry>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return <HistoryEntry>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <HistoryEntry>[];
      return decoded
          .map(HistoryEntry.fromJson)
          .whereType<HistoryEntry>()
          .toList();
    } on FormatException {
      // Corrupted storage should never crash the calculator.
      return <HistoryEntry>[];
    }
  }

  static Future<void> saveHistory(List<HistoryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = entries.take(maxEntries).toList();
    await prefs.setString(
      _historyKey,
      jsonEncode(trimmed.map((entry) => entry.toJson()).toList()),
    );
  }

  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  /// Returns null when the user has never chosen a theme.
  static Future<bool?> loadDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey);
  }

  static Future<void> saveDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, isDark);
  }
}
