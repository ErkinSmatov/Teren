import 'package:dartvex/dartvex.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_auth_provider.dart';
import '../../../core/convex/convex_providers.dart';
import '../domain/meal_draft.dart';

/// Ошибка, понятная человеку.
class MealApiException implements Exception {
  const MealApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Вызовы бэкенда для добавления и правки блюд.
class MealApi {
  MealApi(this._client);

  final ConvexClientWithAuth<ConvexAuthTokens> _client;

  /// ИИ разбирает описание блюда на ингредиенты.
  Future<DetectedMeal> detectFromText(String description) => _detect(
    () => _client.action('meals/analyze/detectMealFromText:default', {
      'description': description,
    }),
  );

  Future<DetectedMeal> _detect(Future<dynamic> Function() call) async {
    // Детекция без побочных эффектов: при обрыве связи повторяем один раз.
    for (var attempt = 1; ; attempt++) {
      try {
        final result = await call();
        return DetectedMeal.fromJson(Map<String, dynamic>.from(result as Map));
      } on ConvexException catch (e) {
        if (e.retryable && attempt < 2) continue;
        throw _humanize(e);
      }
    }
  }

  /// Сохраняет блюдо; дальше бэкенд сам считает нутриенты.
  Future<String> confirm({
    required String mealName,
    required List<DraftItem> items,
    String? description,
    String? photoStorageId,
    DateTime? eatenAt,
  }) async {
    try {
      final id = await _client.mutate('meals/confirmMeal:default', {
        'mealName': mealName.trim().isEmpty ? 'Блюдо' : mealName.trim(),
        'items': [
          for (final i in items)
            if (i.isValid) i.toConfirmJson(),
        ],
        'description': ?description,
        'photoStorageId': ?photoStorageId,
        if (eatenAt != null)
          'eatenAt': eatenAt.millisecondsSinceEpoch.toDouble(),
      });
      return id as String;
    } on ConvexException catch (e) {
      throw _humanize(e);
    }
  }

  /// Мягкое удаление: блюдо пропадает из дня и итогов.
  Future<void> delete(String mealId) =>
      _client.mutate('meals/updateMeal:default', {
        'id': mealId,
        'meal': {'status': 'deleted'},
      });

  /// Повторная обработка блюда, если бэкенд упал на подсчёте.
  Future<void> retry(String mealId) => _client.mutate(
    'meals/retryProcessDetectedItems:default',
    {'mealId': mealId},
  );

  MealApiException _humanize(ConvexException e) {
    final data = e.data;
    if (data is Map && data['kind'] == 'RateLimited') {
      return const MealApiException('Вы достигли дневного лимита функций ИИ.');
    }
    return const MealApiException('Ошибка при анализе блюда');
  }
}

final mealApiProvider = Provider<MealApi>(
  (ref) => MealApi(ref.watch(convexClientProvider)),
);
