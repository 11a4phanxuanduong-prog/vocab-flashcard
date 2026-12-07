import 'package:flutter/material.dart';

import '../../data/repositories/settings_repository.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._repository);

  final SettingsRepository _repository;

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    final saved = await _repository.getThemeMode();
    _mode = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _repository.setThemeMode(mode.name);
  }
}
