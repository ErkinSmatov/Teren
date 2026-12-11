import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Способ добавить запись из центральной кнопки «+».
class AddOption {
  const AddOption({
    required this.label,
    required this.icon,
    required this.route,
    this.isPro = false,
    this.isAiFeature = false,
    this.supportsDate = true,
  });

  final String label;
  final IconData icon;
  final String route;
  final bool isPro;
  final bool isAiFeature;

  /// Можно ли добавить запись за прошлый день.
  final bool supportsDate;
}

const describeOption = AddOption(
  label: 'Описать',
  icon: LucideIcons.penLine,
  route: '/add/describe',
  isPro: true,
  isAiFeature: true,
);
const cameraOption = AddOption(
  label: 'Сканировать',
  icon: LucideIcons.scan,
  route: '/add/camera',
  isAiFeature: true,
);
const favoritesOption = AddOption(
  label: 'Избранное',
  icon: LucideIcons.star,
  route: '/add/favorites',
);
const glucoseOption = AddOption(
  label: 'Сахар',
  icon: LucideIcons.droplet,
  route: '/add/glucose',
  supportsDate: false,
);
const bloodPressureOption = AddOption(
  label: 'Давление',
  icon: LucideIcons.heartPulse,
  route: '/add/blood-pressure',
  supportsDate: false,
);

const mealAddOptions = [describeOption, cameraOption, favoritesOption];

/// Пользователям с глюкометром добавляем сахар и давление.
List<AddOption> tabAddOptions({required bool isGlucometer}) => isGlucometer
    ? [...mealAddOptions, glucoseOption, bloodPressureOption]
    : mealAddOptions;
