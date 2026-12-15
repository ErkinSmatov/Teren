import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_providers.dart';
import '../domain/meal_details.dart';
import '../domain/meal_item.dart';

/// Подписка на одно блюдо. `null` — блюдо удалено или не найдено.
final mealDetailsProvider = Provider.autoDispose
    .family<AsyncValue<MealDetails?>, String>((ref, id) {
      return ref
          .watch(
            convexQueryProvider(
              ConvexQuery('meals/getMeal:default', {'mealId': id}),
            ),
          )
          .whenData(
            (v) => v == null
                ? null
                : MealDetails.fromJson(Map<String, dynamic>.from(v as Map)),
          );
    });

/// Подписка на ингредиент. `null` — ингредиент удалён
/// (например, блюдо пересчитали после исправления).
final mealItemProvider = Provider.autoDispose
    .family<AsyncValue<MealItemDetails?>, String>((ref, id) {
      return ref
          .watch(
            convexQueryProvider(
              ConvexQuery('mealItems/getMealItem:default', {'mealItemId': id}),
            ),
          )
          .whenData(
            (v) => v == null ? null : MealItemDetails.fromJson(v as Map),
          );
    });
