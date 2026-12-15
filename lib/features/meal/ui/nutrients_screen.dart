import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/format/ru_date.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../home/data/home_providers.dart';
import '../../home/domain/meal.dart';
import '../data/meal_providers.dart';
import '../domain/nutrients.dart';

/// Чей состав показываем. Равенство по значению: источник служит
/// ключом провайдера, и новый экземпляр при перестройке не должен
/// пересоздавать подписку.
sealed class NutrientsSource {
  const NutrientsSource();

  Object get _key;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      (other as NutrientsSource)._key == _key;

  @override
  int get hashCode => Object.hash(runtimeType, _key);
}

/// День текущей недели: 0 — понедельник.
class DayNutrients extends NutrientsSource {
  const DayNutrients(this.dayIndex);
  final int dayIndex;
  @override
  Object get _key => dayIndex;
}

class MealNutrients extends NutrientsSource {
  const MealNutrients(this.mealId);
  final String mealId;
  @override
  Object get _key => mealId;
}

class MealItemNutrients extends NutrientsSource {
  const MealItemNutrients(this.mealItemId);
  final String mealItemId;
  @override
  Object get _key => mealItemId;
}

typedef _Data = ({String title, Nutrients nutrients});

final _nutrientsProvider = Provider.autoDispose
    .family<AsyncValue<_Data?>, NutrientsSource>((ref, source) {
      switch (source) {
        case DayNutrients(:final dayIndex):
          final day = ref.watch(weekBoundsProvider).day(dayIndex);
          return ref.watch(weekMealsProvider).whenData((week) {
            final meals = dayIndex < week.length ? week[dayIndex] : <Meal>[];
            return (
              title: weekdayDayMonth(day),
              nutrients: Nutrients.sum(meals.map((m) => m.nutrients)),
            );
          });
        case MealNutrients(:final mealId):
          return ref
              .watch(mealDetailsProvider(mealId))
              .whenData(
                (d) => d == null
                    ? null
                    : (
                        title: d.meal.name ?? 'Блюдо',
                        nutrients: d.meal.nutrients,
                      ),
              );
        case MealItemNutrients(:final mealItemId):
          return ref
              .watch(mealItemProvider(mealItemId))
              .whenData(
                (i) => i == null
                    ? null
                    : (
                        title: '${i.name}, ${i.grams.round()} г',
                        nutrients: i.nutrients,
                      ),
              );
      }
    });

/// Подробный состав: каждая группа — карточка, у показателя полоса
/// с отмеченным ориентиром на день.
class NutrientsScreen extends ConsumerWidget {
  const NutrientsScreen({super.key, required this.source});

  final NutrientsSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_nutrientsProvider(source));
    final data = async.value;
    return AppScreen(
      title: 'Нутриенты',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (async.hasValue && data == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('Нет данных')),
            )
          else ...[
            ScreenTitle(
              title: data?.title ?? '',
              description:
                  'Полоса показывает, сколько набралось. '
                  'Светлая зона — ориентир на день.',
            ),
            for (final group in nutrientGroups)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _GroupCard(
                  group: group,
                  nutrients: data?.nutrients ?? Nutrients.empty,
                ),
              ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.nutrients});

  final NutrientGroup group;
  final Nutrients nutrients;

  Color _tone(AppColors c) => switch (group.tone) {
    NutrientGroupTone.carb => c.carb,
    NutrientGroupTone.fat => c.fat,
    NutrientGroupTone.protein => c.protein,
    NutrientGroupTone.violet => c.violet,
    NutrientGroupTone.blue => c.blue,
    NutrientGroupTone.neutral => c.mutedForeground,
  };

  @override
  Widget build(BuildContext context) {
    final color = _tone(context.colors);
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 8,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              Text(
                group.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          for (final m in group.metrics)
            _MetricRow(
              metric: m,
              value: nutrients.grams(group.key, m.key) * m.unit.perGram,
              color: color,
            ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.metric,
    required this.value,
    required this.color,
  });

  final NutrientMetric metric;
  final double value;
  final Color color;

  String get _formatted {
    if (value == 0) return '0';
    if (value >= 20) return value.round().toString();
    final s = value.toStringAsFixed(1);
    // Русская запись дробей — через запятую.
    return (s.endsWith('.0') ? s.substring(0, s.length - 2) : s).replaceAll(
      '.',
      ',',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final max = metric.scaleMax;
    double frac(double v) => (v / max).clamp(0.0, 1.0);
    return Semantics(
      label:
          '${metric.label}: $_formatted ${metric.unit.label}, '
          'ориентир ${_trim(metric.low)}–${_trim(metric.high)}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(metric.label, style: const TextStyle(fontSize: 14)),
              ),
              Text(
                '$_formatted ${metric.unit.label}',
                style: AppTheme.numeric(size: 14, weight: FontWeight.w500),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              return SizedBox(
                height: 8,
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: c.muted,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Positioned(
                      left: w * frac(metric.low),
                      width: w * (frac(metric.high) - frac(metric.low)),
                      top: 0,
                      bottom: 0,
                      child: Container(color: color.withValues(alpha: 0.18)),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: frac(value)),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      builder: (_, f, _) => Container(
                        width: w * f,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

String _trim(double v) => v == v.roundToDouble()
    ? v.round().toString()
    : v.toString().replaceAll('.', ',');
