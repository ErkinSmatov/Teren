import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/format/ru_date.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../health/ui/widgets/blood_pressure_summary.dart';
import '../../health/ui/widgets/glucose_summary.dart';
import '../../home/domain/meal.dart';
import '../../onboarding/domain/onboarding_data.dart';
import '../../home/ui/widgets/calorie_card.dart';
import '../../home/ui/widgets/nutrient_tiles.dart';
import '../../home/ui/widgets/recent_meals.dart';
import '../data/observer_providers.dart';
import 'access_logger.dart';

/// Данные наблюдаемого за сегодня. Только просмотр.
class ObservedPatientScreen extends ConsumerWidget {
  const ObservedPatientScreen({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(patientTodayProvider(patientId));
    final c = context.colors;

    return AccessLogger(
      patientId: patientId,
      sections: const ['meals', 'glucose', 'bloodPressure', 'steps'],
      child: switch (data) {
        AsyncData(:final value) => AppScreen(
          title: value.displayName,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ScreenTitle(
                      title: value.displayName,
                      description: weekdayDayMonth(DateTime.now()),
                    ),
                  ),
                  Pressable(
                    label: 'История',
                    onTap: () =>
                        context.push(Routes.observedHistory(patientId)),
                    child: GlassPill(
                      minWidth: 44,
                      child: Icon(
                        LucideIcons.history,
                        size: 20,
                        color: c.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassPill(
                    minWidth: 56,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 20,
                          color: c.orange,
                        ),
                        Text(
                          '${value.streak}',
                          style: AppTheme.numeric(size: 16),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              RecentMeals(meals: value.meals),
              CalorieCard(
                eaten: DayTotals.of(value.meals).macros,
                targets: value.targets == null
                    ? NutritionTargets.fallback
                    : NutritionTargets.fromJson(value.targets!),
                steps: value.movement?.steps ?? 0,
                distanceMeters: (value.movement?.distanceMeters ?? 0)
                    .toDouble(),
              ),
              const SizedBox(height: 18),
              NutrientTiles(micros: DayTotals.of(value.meals).micros),
              if (value.isGlucometerTrack) ...[
                GlucoseSummary(
                  day: DateTime.now(),
                  readings: value.glucose,
                  weekReadings: value.glucose,
                  meals: const <Meal>[],
                ),
                BloodPressureSummary(readings: value.bloodPressure),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
        AsyncError() => const AppScreen(
          title: 'Ошибка',
          body: Padding(
            padding: EdgeInsets.only(top: 64),
            child: Text(
              'Нет доступа к данным. Возможно, доступ отозвали.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        _ => const AppScreen(
          title: 'Загрузка…',
          body: Padding(
            padding: EdgeInsets.only(top: 64),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      },
    );
  }
}
