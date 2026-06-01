import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/meal_log.dart';

class DailyHistoryNotifier extends StateNotifier<List<MealLog>> {
  DailyHistoryNotifier() : super([]) {
    _loadHistory();
  }

  static const _keyHistory = 'meal_history_log';

  /// Loads persisted meal records from local cache.
  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? historyJson = prefs.getStringList(_keyHistory);
      if (historyJson != null) {
        state = historyJson
            .map((item) => MealLog.fromJson(json.decode(item) as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      // Graceful fallback during startup
    }
  }

  /// Commits current logged list to local cache.
  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> historyJson =
          state.map((item) => json.encode(item.toJson())).toList();
      await prefs.setStringList(_keyHistory, historyJson);
    } catch (_) {
      // Graceful fallback
    }
  }

  /// Appends a new scanned & confirmed meal to history.
  Future<void> addMeal(MealLog meal) async {
    state = [...state, meal];
    await _saveHistory();
  }

  /// Deletes a specific meal record from history.
  Future<void> removeMeal(String id) async {
    state = state.where((item) => item.id != id).toList();
    await _saveHistory();
  }

  /// Clear all saved history records for testing/resetting.
  Future<void> clearHistory() async {
    state = [];
    await _saveHistory();
  }
}

final dailyHistoryProvider = StateNotifierProvider<DailyHistoryNotifier, List<MealLog>>((ref) {
  return DailyHistoryNotifier();
});
