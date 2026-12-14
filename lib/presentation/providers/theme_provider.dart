import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/repositories/settings_repository.dart';

/// Chế độ sáng/tối và màu chủ đề.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._repository);

  final SettingsRepository _repository;

  ThemeMode _mode = ThemeMode.light;
  ThemeMode get mode => _mode;

  AppPalette _palette = AppPalette.purple;
  AppPalette get palette => _palette;

  Future<void> load() async {
    final saved = await _repository.getThemeMode();
    _mode = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.light,
    );
    final p = await _repository.getPalette();
    _palette = AppPalette.values.firstWhere(
      (v) => v.name == p,
      orElse: () => AppPalette.purple,
    );
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _repository.setThemeMode(mode.name);
  }

  Future<void> setPalette(AppPalette palette) async {
    if (palette == _palette) return;
    _palette = palette;
    notifyListeners();
    await _repository.setPalette(palette.name);
  }
}
