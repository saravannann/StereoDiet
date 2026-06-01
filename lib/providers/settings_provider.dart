import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState {
  final String apiKey;
  final bool useSimulator;

  SettingsState({
    required this.apiKey,
    required this.useSimulator,
  });

  SettingsState copyWith({
    String? apiKey,
    bool? useSimulator,
  }) {
    return SettingsState(
      apiKey: apiKey ?? this.apiKey,
      useSimulator: useSimulator ?? this.useSimulator,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(SettingsState(apiKey: '', useSimulator: true)) {
    _loadSettings();
  }

  static const _keyApiKey = 'gemini_api_key';
  static const _keyUseSimulator = 'use_simulator';

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString(_keyApiKey) ?? '';
      // If API key is empty, default to simulator
      final useSimulator = prefs.getBool(_keyUseSimulator) ?? apiKey.isEmpty;
      state = SettingsState(apiKey: apiKey, useSimulator: useSimulator);
    } catch (_) {
      // Graceful fallback if SharedPreferences is not initialized yet
    }
  }

  Future<void> setApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApiKey, key);
    // If setting an empty key, auto-enable simulator. If setting a valid key, auto-disable simulator.
    state = state.copyWith(apiKey: key, useSimulator: key.trim().isEmpty);
    await prefs.setBool(_keyUseSimulator, state.useSimulator);
  }

  Future<void> setUseSimulator(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyUseSimulator, value);
    state = state.copyWith(useSimulator: value);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});
