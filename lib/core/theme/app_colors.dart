import 'package:flutter/material.dart';

/// Màu chủ đề người dùng có thể chọn trong Cài đặt.
enum AppPalette {
  purple(Color(0xFF7C4DFF), 'Tím', 'Purple'),
  blue(Color(0xFF2F80ED), 'Xanh dương', 'Blue'),
  green(Color(0xFF10B981), 'Xanh lá', 'Green'),
  orange(Color(0xFFF97316), 'Cam', 'Orange');

  const AppPalette(this.color, this.labelVi, this.labelEn);

  final Color color;
  final String labelVi;
  final String labelEn;
}

class AppColors {
  AppColors._();

  /// Màu mặc định của thương hiệu (tím).
  static const Color seed = Color(0xFF7C4DFF);

  static const Color navy = Color(0xFF1E293B);
  static const Color slate = Color(0xFF64748B);
  static const Color line = Color(0xFFE2E8F0);
  static const Color canvas = Color(0xFFF8FAFC);
  static const Color mint = Color(0xFFC6F5E9);
  static const Color mintDark = Color(0xFF0F766E);
  static const Color danger = Color(0xFFE11D48);

  /// Bảng màu cho bộ từ. Trong CSDL chỉ lưu chỉ số (index) của màu.
  static const List<Color> deckPalette = [
    Color(0xFF7C4DFF),
    Color(0xFF00A896),
    Color(0xFFEF6C00),
    Color(0xFFD81B60),
    Color(0xFF2F80ED),
    Color(0xFF43A047),
    Color(0xFF546E7A),
  ];

  static Color deckColor(int index) =>
      deckPalette[index.abs() % deckPalette.length];
}
