import '../../home/domain/meal.dart';

/// Ингредиент сохранённого блюда.
class MealItemRow {
  const MealItemRow({
    required this.id,
    required this.name,
    required this.grams,
    required this.calories,
  });

  final String id;
  final String name;
  final double grams;
  final double calories;

  factory MealItemRow.fromJson(Map<String, dynamic> j) {
    final per100 = Macros.fromJson(j['macrosPer100g'] as Map?);
    final grams = (j['grams'] as num).toDouble();
    final food = j['food'] as Map?;
    final names = food?['name'] as Map?;
    return MealItemRow(
      id: j['_id'] as String,
      name: food == null
          ? 'Продукт недоступен'
          : (names?['ru'] as String?) ?? (names?['en'] as String? ?? ''),
      grams: grams,
      calories: per100.kcalFromMacros * grams / 100,
    );
  }
}

/// Блюдо целиком: шапка из `meals` и ингредиенты из `mealItems`.
class MealDetails {
  const MealDetails({
    required this.meal,
    required this.items,
    this.confirmedCount = 0,
  });

  final Meal meal;
  final List<MealItemRow> items;

  /// Сколько ингредиентов человек подтвердил. Без них блюдо
  /// нельзя сохранить в избранное: нечего будет повторить.
  final int confirmedCount;

  bool get canFavorite => isDone && confirmedCount > 0;

  bool get isError => meal.status == 'error';
  bool get isDone => meal.status == 'done';

  factory MealDetails.fromJson(Map<String, dynamic> j) => MealDetails(
    meal: Meal.fromJson(Map<String, dynamic>.from(j['meal'] as Map)),
    confirmedCount:
        ((j['meal'] as Map)['confirmedItems'] as List?)?.length ?? 0,
    items: [
      for (final i in (j['mealItems'] as List? ?? const []))
        MealItemRow.fromJson(Map<String, dynamic>.from(i as Map)),
    ],
  );
}
