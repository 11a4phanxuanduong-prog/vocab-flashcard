/// Các hằng số dùng chung toàn ứng dụng.
class AppConstants {
  AppConstants._();

  static const String appName = 'VocabUp';

  /// Mốc đầu khi đọc lịch sử học: đọc toàn bộ để chuỗi ngày không bị cắt ngắn.
  static final DateTime historyStart = DateTime(2000);

  static const Duration splashDuration = Duration(milliseconds: 1500);
  static const Duration pageTransition = Duration(milliseconds: 400);
  static const Duration searchDebounce = Duration(milliseconds: 300);

  static const double pagePadding = 16;

  /// Giới hạn bề rộng nội dung để hiển thị tốt trên cả điện thoại nhỏ và máy tính bảng.
  static const double maxContentWidth = 600;

  /// Ngôn ngữ của bộ từ (mã dùng cho Text-to-Speech).
  static const List<LanguageOption> languages = [
    LanguageOption('en-US', 'Tiếng Anh (Mỹ)'),
    LanguageOption('en-GB', 'Tiếng Anh (Anh)'),
    LanguageOption('ja-JP', 'Tiếng Nhật'),
    LanguageOption('ko-KR', 'Tiếng Hàn'),
    LanguageOption('zh-CN', 'Tiếng Trung'),
    LanguageOption('fr-FR', 'Tiếng Pháp'),
  ];

  static String languageLabel(String code) {
    for (final l in languages) {
      if (l.code == code) return l.label;
    }
    return code;
  }

  /// Loại từ.
  static const List<String> partsOfSpeech = [
    'n',
    'v',
    'adj',
    'adv',
    'prep',
    'conj',
    'pron',
    'interj',
    'phrase',
  ];
}

class LanguageOption {
  const LanguageOption(this.code, this.label);

  final String code;
  final String label;
}
