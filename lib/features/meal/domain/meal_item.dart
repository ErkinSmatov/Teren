import '../../home/domain/meal.dart';
import 'nutrients.dart';

/// Ингредиент блюда для своего экрана: продукт, граммы и состав на 100 г.
class MealItemDetails {
  const MealItemDetails({
    required this.id,
    required this.mealId,
    required this.name,
    required this.grams,
    required this.macrosPer100g,
    required this.healthScore,
    required this.nutrientsPer100g,
  });

  final String id;
  final String mealId;
  final String name;
  final double grams;
  final Macros macrosPer100g;

  /// Оценка полезности продукта, 0–100. От граммов не зависит.
  final double healthScore;
  final Nutrients nutrientsPer100g;

  Macros macrosFor(double g) => Macros(
    calories: macrosPer100g.calories * g / 100,
    protein: macrosPer100g.protein * g / 100,
    carbs: macrosPer100g.carbs * g / 100,
    fat: macrosPer100g.fat * g / 100,
  );

  Nutrients get nutrients => nutrientsPer100g.scale(grams / 100);

  factory MealItemDetails.fromJson(Map json) {
    final food = json['food'] as Map?;
    final names = food?['name'] as Map?;
    return MealItemDetails(
      id: json['_id'] as String,
      mealId: json['mealId'] as String,
      name: food == null
          ? 'Продукт недоступен'
          : (names?['ru'] as String?) ?? (names?['en'] as String? ?? ''),
      grams: (json['grams'] as num).toDouble(),
      macrosPer100g: Macros.fromJson(json['macrosPer100g']),
      healthScore: Micros.fromJson(json['microsPer100g']).score,
      nutrientsPer100g: Nutrients.fromJson(json['nutrientsPer100g']),
    );
  }
}
