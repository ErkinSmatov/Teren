import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/format/ru_date.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../health/ui/widgets/blood_pressure_summary.dart';
import '../../health/ui/widgets/glucose_summary.dart';
import '../../home/data/home_providers.dart';
import '../../home/domain/meal.dart';
import '../../home/ui/widgets/calorie_card.dart';
import '../../home/ui/widgets/nutrient_tiles.dart';
import '../../home/ui/widgets/recent_meals.dart';
import '../../profile/data/profile_providers.dart';
import '../data/history_providers.dart';

/// История одного дня: еда, калории, нутриенты, а в программах
/// с глюкометром — сахар и давление. Только просмотр.
class HistoryDayScreen extends ConsumerWidget {
  const HistoryDayScreen({super.key, required this.date});

  /// «2026-12-15».
  final String date;

  static DateTime? _parse(String s) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
    if (m == null) return null;
    final d = DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    // Отсекаем «2026-02-31» и подобное: DateTime его молча переносит.
    return d.month == int.parse(m[2]!) ? d : null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = _parse(date);
    if (day == null) {
      return const AppScreen(
        title: 'Ошибка',
        body: _Empty('Не удалось открыть этот день.'),
      );
    }

    final month = MonthBounds(day).first;
    final i = day.day - 1;
    final health = ref.watch(hasHealthBlocksProvider);
    final meals = ref.watch(monthMealsProvider(month));
    final movement = ref.watch(monthMovementProvider(month));
    final glucose = health ? ref.watch(monthGlucoseProvider(month)) : null;
    final pressure = health
        ? ref.watch(monthBloodPressureProvider(month))
        : null;

    final title = dayMonth(day);
    final loading =
        !meals.hasValue ||
        !movement.hasValue ||
        (glucose != null && !glucose.hasValue) ||
        (pressure != null && !pressure.hasValue);
    if (loading) {
      final failed = meals.hasError || movement.hasError;
      return AppScreen(
        title: failed ? 'Ошибка' : title,
        body: failed
            ? const _Empty(
                'Не удалось загрузить историю. Проверьте соединение '
                'и попробуйте ещё раз.',
              )
            : const Padding(
                padding: EdgeInsets.only(top: 64),
                child: Center(child: CircularProgressIndicator()),
              ),
      );
    }

    final dayMeals = meals.value!.elementAtOrNull(i) ?? const <Meal>[];
    final dayMovement = movement.value!.elementAtOrNull(i);
    final dayGlucose = glucose?.value!.elementAtOrNull(i) ?? const [];
    final dayPressure = pressure?.value!.elementAtOrNull(i) ?? const [];
    final hasData =
        dayMeals.isNotEmpty ||
        dayGlucose.isNotEmpty ||
        dayPressure.isNotEmpty ||
        dayMovement != null;
    final totals = DayTotals.of(dayMeals);

    return AppScreen(
      title: title,
      body: !hasData
          ? const _Empty(
              'Записи о питании и показателях за эту дату отсутствуют. '
              'Выберите другой день в календаре.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RecentMeals(
                  meals: dayMeals,
                  onOpen: (m) => context.push(Routes.meal(m.id)),
                ),
                CalorieCard(
                  eaten: totals.macros,
                  targets: ref.watch(targetsProvider),
                  steps: dayMovement?.steps ?? 0,
                  distanceMeters: (dayMovement?.distanceMeters ?? 0).toDouble(),
                ),
                const SizedBox(height: 18),
                NutrientTiles(micros: totals.micros),
                if (health) ...[
                  // Оценку по еде не строим: она считается от «сейчас».
                  GlucoseSummary(
                    day: day,
                    readings: dayGlucose,
                    weekReadings: dayGlucose,
                    meals: const [],
                  ),
                  BloodPressureSummary(readings: dayPressure),
                ],
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.body);

  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 64, 24, 0),
    child: Column(
      spacing: 8,
      children: [
        const Text(
          'Нет данных за этот день',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: context.colors.mutedForeground.withValues(alpha: 0.5),
          ),
        ),
      ],
    ),
  );
}
