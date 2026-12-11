import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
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

    void soon(String what) => ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text('$what — скоро')));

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
                CalorieCard(eaten: totals.macros, targets: targets),
                const SizedBox(height: 18),
                NutrientTiles(
                  micros: totals.micros,
                  onOpenQuality: () => soon('Разбор нутриентов'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
