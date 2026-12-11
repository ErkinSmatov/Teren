import 'package:material_ui/material_ui.dart';

/// Палитра приложения (перенесена из lib/ui/palettes.ts).
///
/// Правило светлой темы: заливки (кнопка, тумблер, выбранный день,
/// бейдж Pro) — [primary]; текст и иконки на такой заливке —
/// [primaryForeground]; акцентный текст, линии и иконки на поверхности —
/// [accentText]. [primary] как цвет текста на светлом фоне не использовать.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.base,
    required this.primary,
    required this.primaryLight,
    required this.primaryForeground,
    required this.accentText,
    required this.background,
    required this.foreground,
    required this.muted,
    required this.mutedForeground,
    required this.secondary,
    required this.destructive,
    required this.calorie,
    required this.carb,
    required this.protein,
    required this.fat,
    required this.health,
    required this.fiber,
    required this.sugar,
    required this.sodium,
    required this.red,
    required this.orange,
    required this.amber,
    required this.green,
    required this.sky,
    required this.blue,
    required this.violet,
  });

  final Color base;
  final Color primary;
  final Color primaryLight;
  final Color primaryForeground;
  final Color accentText;
  final Color background;
  final Color foreground;
  final Color muted;
  final Color mutedForeground;
  final Color secondary;
  final Color destructive;
  final Color calorie;
  final Color carb;
  final Color protein;
  final Color fat;
  final Color health;
  final Color fiber;
  final Color sugar;
  final Color sodium;
  final Color red;
  final Color orange;
  final Color amber;
  final Color green;
  final Color sky;
  final Color blue;
  final Color violet;

  static const light = AppColors(
    base: Color(0xFFFFFFFF),
    primary: Color(0xFFC9F14C),
    primaryLight: Color(0xFFE4F8A5),
    primaryForeground: Color(0xFF030712),
    accentText: Color(0xFF4D6309),
    background: Color(0xFFEEEFF2),
    foreground: Color(0xFF030712),
    muted: Color(0xFFF3F4F6),
    mutedForeground: Color(0xFF606775),
    secondary: Color(0xFFE5E7EB),
    destructive: Color(0xFFEF4444),
    calorie: Color(0xFF030712),
    carb: Color(0xFFEAB308),
    protein: Color(0xFFEF4444),
    fat: Color(0xFF10B981),
    health: Color(0xFF16A34A),
    fiber: Color(0xFFF97316),
    sugar: Color(0xFFEC4899),
    sodium: Color(0xFF06B6D4),
    red: Color(0xFFEF4444),
    orange: Color(0xFFF97316),
    amber: Color(0xFFF59E0B),
    green: Color(0xFF16A34A),
    sky: Color(0xFF0EA5E9),
    blue: Color(0xFF3B82F6),
    violet: Color(0xFF8B5CF6),
  );

  static const dark = AppColors(
    base: Color(0xFF272C35),
    primary: Color(0xFFC9F14C),
    primaryLight: Color(0xFFC9F14C),
    primaryForeground: Color(0xFF0A0D12),
    accentText: Color(0xFFC9F14C),
    background: Color(0xFF0A0D12),
    foreground: Color(0xFFF3F5F9),
    muted: Color(0xFF15181F),
    mutedForeground: Color(0xFF9299A5),
    // В тёмной теме только с низкой прозрачностью (границы).
    secondary: Color(0xFFFFFFFF),
    destructive: Color(0xFFE94545),
    calorie: Color(0xFFF3F5F9),
    carb: Color(0xFFEAB308),
    protein: Color(0xFFEF4444),
    fat: Color(0xFF10B981),
    health: Color(0xFF869781),
    fiber: Color(0xFFF97316),
    sugar: Color(0xFFEC4899),
    sodium: Color(0xFF06B6D4),
    red: Color(0xFFE94545),
    orange: Color(0xFFF97316),
    amber: Color(0xFFF59E0B),
    green: Color(0xFF869781),
    sky: Color(0xFF0EA5E9),
    blue: Color(0xFF3B82F6),
    violet: Color(0xFF8B5CF6),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

/// Короткий доступ: `context.colors.primary`.
extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
