import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  /// Màu gốc để Material 3 sinh ra toàn bộ bảng màu sáng/tối.
  static const Color seed = Color(0xFF4F6BED);

  /// Bảng màu cho bộ từ. Trong CSDL chỉ lưu chỉ số (index) của màu.
  static const List<Color> deckPalette = [
    Color(0xFF4F6BED),
    Color(0xFF00A896),
    Color(0xFFEF6C00),
    Color(0xFFD81B60),
    Color(0xFF7E57C2),
    Color(0xFF43A047),
    Color(0xFF546E7A),
  ];

  static Color deckColor(int index) =>
      deckPalette[index.abs() % deckPalette.length];
}
