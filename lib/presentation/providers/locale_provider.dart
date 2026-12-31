import 'package:flutter/material.dart';

import '../../data/repositories/settings_repository.dart';

/// Ngôn ngữ giao diện: tiếng Việt (mặc định) hoặc tiếng Anh.
class LocaleProvider extends ChangeNotifier {
  LocaleProvider(this._repository, {this.onChanged});

  final SettingsRepository _repository;

  /// Gọi sau khi lưu ngôn ngữ mới, để thông báo đã lên lịch cũng đổi theo.
  final Future<void> Function()? onChanged;

  Locale _locale = const Locale('vi');
  Locale get locale => _locale;
  bool get isVietnamese => _locale.languageCode == 'vi';

  Future<void> load() async {
    final code = await _repository.getLanguage();
    if (code == 'en' || code == 'vi') {
      _locale = Locale(code!);
      notifyListeners();
    }
  }

  Future<void> setLanguage(String code) async {
    if (code == _locale.languageCode) return;
    _locale = Locale(code);
    notifyListeners();
    await _repository.setLanguage(code);
    await onChanged?.call();
  }
}

extension TrContext on BuildContext {
  /// Chọn chuỗi theo ngôn ngữ hiện tại. Widget gọi hàm này sẽ tự dựng lại khi đổi ngôn ngữ.
  ///
  /// Đọc từ [Localizations] (MaterialApp đã gán locale theo [LocaleProvider]) nên gọi được cả
  /// trong build lẫn trong hàm xử lý sự kiện.
  String tr(String vi, String en) =>
      Localizations.localeOf(this).languageCode == 'vi' ? vi : en;
}
