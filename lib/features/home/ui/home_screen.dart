import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../health/data/health_providers.dart';
import '../../health/ui/widgets/blood_pressure_summary.dart';
import '../../health/ui/widgets/glucose_summary.dart';
import '../../profile/data/profile_providers.dart';
import '../data/home_providers.dart';
import '../domain/meal.dart';
import 'widgets/calorie_card.dart';
import 'widgets/day_selector.dart';
import 'widgets/home_header.dart';
import 'widgets/nutrient_tiles.dart';
import 'widgets/recent_meals.dart';

/// Главная: приветствие, неделя, рацион дня, калории и качество питания.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selected = ref.watch(selectedDayProvider);
    final targets = ref.watch(targetsProvider);
    final week =
        ref.watch(weekMealsProvider).value ?? List.generate(7, (_) => <Meal>[]);
    final dayMeals = week.elementAtOrNull(selected) ?? const <Meal>[];
    final totals = DayTotals.of(dayMeals);
    final weekTotals = [for (final d in week) DayTotals.of(d).macros];
    final screenHeight = MediaQuery.sizeOf(context).height;
    final showHealth = ref.watch(hasHealthBlocksProvider);
    final movement = ref
        .watch(weekMovementProvider)
        .value
        ?.elementAtOrNull(selected);

    return Scaffold(
      body: Stack(
        children: [
          // Светлая тема: лаймовое сияние сверху, тёмная — ровный фон.
          if (!dark)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: screenHeight * 0.75,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        c.primaryLight.withValues(alpha: 0.75),
                        c.background,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            bottom: false,
            child: ListView(
              // Нижний отступ — под плавающую панель вкладок.
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
              children: [
                const HomeHeader(),
                DaySelector(weekTotals: weekTotals),
                RecentMeals(
                  meals: dayMeals,
                  onAdd: () => context.push(Routes.describe),
                  onOpen: (meal) => context.push(Routes.meal(meal.id)),
                ),
                CalorieCard(
                  eaten: totals.macros,
                  targets: targets,
                  steps: movement?.steps ?? 0,
                  distanceMeters: (movement?.distanceMeters ?? 0).toDouble(),
                ),
                const SizedBox(height: 18),
                NutrientTiles(
                  micros: totals.micros,
                  onOpenQuality: () =>
                      context.push(Routes.dayNutrients(selected)),
                ),
                if (showHealth)
                  ..._healthBlocks(context, ref, selected, dayMeals),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _healthBlocks(
    BuildContext context,
    WidgetRef ref,
    int selected,
    List<Meal> dayMeals,
  ) {
    final glucose =
        ref.watch(weekGlucoseProvider).value ??
        List.generate(7, (_) => const []);
    final pressure =
        ref.watch(weekBloodPressureProvider).value ??
        List.generate(7, (_) => const []);
    return [
      GlucoseSummary(
        day: ref.watch(weekBoundsProvider).day(selected),
        readings: glucose.elementAtOrNull(selected) ?? const [],
        weekReadings: [for (final d in glucose) ...d],
        meals: dayMeals,
        onOpenLog: () => context.push(Routes.glucoseLog),
        onAdd: () => context.push(Routes.addGlucose),
      ),
      BloodPressureSummary(
        readings: pressure.elementAtOrNull(selected) ?? const [],
        onOpenLog: () => context.push(Routes.bloodPressureLog),
        onAdd: () => context.push(Routes.addBloodPressure),
      ),
    ];
  }
}
