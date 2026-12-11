import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Темы приложения. Основной шрифт — Manrope (400 и 600),
/// для крупных цифр — Outfit (см. [AppTheme.numeric]).
abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  /// Стиль крупных чисел (калории, граммы).
  static TextStyle numeric({
    double size = 32,
    FontWeight weight = FontWeight.w600,
  }) => GoogleFonts.outfit(fontSize: size, fontWeight: weight);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: c.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: brightness,
        primary: c.primary,
        onPrimary: c.primaryForeground,
        surface: c.base,
        onSurface: c.foreground,
        error: c.destructive,
      ),
      textTheme: GoogleFonts.manropeTextTheme(
        base.textTheme,
      ).apply(bodyColor: c.foreground, displayColor: c.foreground),
      splashFactory: NoSplash.splashFactory,
      // Лаймовый текст на светлом фоне почти не читается, поэтому
      // текстовые кнопки и курсор — цвета основного текста.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.foreground,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.base,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.foreground,
        selectionHandleColor: c.foreground,
      ),
      extensions: [c],
    );
  }
}
