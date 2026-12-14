import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light([AppPalette palette = AppPalette.purple]) =>
      _build(Brightness.light, palette.color);

  static ThemeData dark([AppPalette palette = AppPalette.purple]) =>
      _build(Brightness.dark, palette.color);

  static ThemeData _build(Brightness brightness, Color primary) {
    final isDark = brightness == Brightness.dark;
    final canvas = isDark ? const Color(0xFF0F172A) : AppColors.canvas;
    final card = isDark ? AppColors.navy : Colors.white;
    final text = isDark ? const Color(0xFFF1F5F9) : AppColors.navy;
    final muted = isDark ? const Color(0xFF94A3B8) : AppColors.slate;
    final line = isDark ? const Color(0xFF334155) : AppColors.line;
    final tint = Color.alphaBlend(
      primary.withValues(alpha: isDark ? 0.22 : 0.12),
      card,
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: tint,
      onPrimaryContainer: isDark ? Colors.white : primary,
      surface: canvas,
      onSurface: text,
      onSurfaceVariant: muted,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHigh: card,
      surfaceContainerHighest: tint,
      outline: line,
      outlineVariant: line,
      error: AppColors.danger,
    );

    final base = ThemeData(brightness: brightness).textTheme;
    final textTheme = base
        .apply(bodyColor: text, displayColor: text)
        .copyWith(
          headlineSmall: base.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800, color: text),
          titleLarge:
              base.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: text),
          titleMedium: base.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700, color: text),
          titleSmall:
              base.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: text),
        );

    final shape20 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: line),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: canvas,
      dividerColor: line,
      dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: canvas,
        foregroundColor: text,
        titleTextStyle: textTheme.titleMedium?.copyWith(fontSize: 17),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: shape20,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: primary,
        titleTextStyle: textTheme.bodyLarge
            ?.copyWith(fontWeight: FontWeight.w600, color: text),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? primary
              : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: text,
          side: BorderSide(color: line, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: line),
        ),
        backgroundColor: card,
        selectedColor: primary,
        labelStyle: TextStyle(fontWeight: FontWeight.w600, color: text),
        secondaryLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        showCheckmark: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
