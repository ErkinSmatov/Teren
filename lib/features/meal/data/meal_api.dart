import 'dart:convert';
import 'dart:typed_data';

import 'package:dartvex/dartvex.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/convex/convex_auth_provider.dart';
import '../../../core/convex/convex_providers.dart';
import '../domain/favorite.dart';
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

  /// ИИ распознаёт блюдо на загруженном фото.
  Future<DetectedMeal> detectFromPhoto(String storageId) => _detect(
    () => _client.action('meals/analyze/detectMealFromPhoto:default', {
      'storageId': storageId,
    }),
  );

  /// Загружает JPEG в хранилище Convex и возвращает storageId.
  Future<String> uploadPhoto(Uint8List jpeg) async {
    try {
      return await ConvexStorage(_client).uploadFile(
        uploadUrlAction: 'storage/generateUploadUrl:default',
        bytes: jpeg,
        filename: 'meal.jpg',
        contentType: 'image/jpeg',
        timeout: const Duration(seconds: 60),
      );
    } catch (_) {
      throw const MealApiException('Не удалось загрузить фото');
    }
  }

  /// Создаёт блюдо по штрихкоду. Если продукта ещё нет в нашей базе,
  /// сначала ищем его в Open Food Facts.
  Future<String> createFromBarcode(String barcode, {DateTime? eatenAt}) async {
    try {
      final known = await _client.query('foods/getFoodByIdentity:default', {
        'identity': {'source': 'off', 'id': barcode},
      });
      final product = known == null ? await _fetchOffProduct(barcode) : null;
      if (known == null && product == null) {
        throw const MealApiException('Продукт не найден');
      }
      final id = await _client
          .action('meals/analyze/analyzeMealBarcode:default', {
            'barcode': barcode,
            'product': ?product,
            if (eatenAt != null)
              'eatenAt': eatenAt.millisecondsSinceEpoch.toDouble(),
          });
      return id as String;
    } on ConvexException catch (e) {
      throw _humanize(e);
    }
  }

  /// Карточка продукта из Open Food Facts: имя и нутриенты на 100 г.
  Future<Map<String, dynamic>?> _fetchOffProduct(String barcode) async {
    const lang = 'ru';
    final uri =
        Uri.https('world.openfoodfacts.net', '/api/v2/product/$barcode', {
          'cc': 'ru',
          'lc': lang,
          'fields': 'code,product_name,product_name_$lang,brands,nutriments',
        });
    final http.Response res;
    try {
      res = await http
          .get(uri, headers: {'User-Agent': 'TerenAI/1.0 (Flutter)'})
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const MealApiException('Нет связи с базой продуктов');
    }
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw const MealApiException('Нет связи с базой продуктов');
    }
    final body = jsonDecode(res.body);
    if (body is! Map || '${body['status']}' == '0') return null;
    final p = body['product'];
    if (p is! Map) return null;

    String? text(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
    final name =
        text(p['product_name_$lang']) ??
        text(p['product_name']) ??
        'Неизвестный продукт';
    final brands = text(p['brands']);
    final nutriments = p['nutriments'];
    return {
      'name': brands == null ? name : '$brands - $name',
      'nutriments': nutriments is Map
          ? Map<String, dynamic>.from(nutriments)
          : <String, dynamic>{},
    };
  }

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

  /// Новые граммы ингредиента; итоги блюда бэкенд пересчитает сам.
  Future<void> updateItemGrams(String mealItemId, int grams) async {
    try {
      await _client.mutate('mealItems/updateMealItem:default', {
        'mealItemId': mealItemId,
        'mealItem': {'grams': grams},
      });
    } on ConvexException catch (e) {
      throw _humanize(e, fallback: 'Не удалось сохранить граммы');
    }
  }

  /// ИИ пересобирает блюдо по фото с учётом поправки человека.
  /// Пока идёт пересчёт, блюдо в статусе processing.
  Future<void> correct(String mealId, String correction) async {
    try {
      await _client.action('meals/analyze/correctMeal:correctMeal', {
        'mealId': mealId,
        'correction': correction,
      });
    } on ConvexException catch (e) {
      throw _humanize(e, fallback: 'Не удалось исправить блюдо');
    }
  }

  /// Сохранённое блюдо из избранного (одним запросом, без подписки).
  Future<Favorite?> getFavorite(String favoriteId) async {
    final v = await _client.query('favorites/getFavorite:default', {
      'favoriteId': favoriteId,
    });
    return v == null ? null : Favorite.fromJson(Map<String, dynamic>.from(v));
  }

  /// Добавляет блюдо в избранное и возвращает id записи.
  Future<String> addFavorite(String mealId) async {
    try {
      final id = await _client.mutate('favorites/addFavoriteFromMeal:default', {
        'mealId': mealId,
      });
      return id as String;
    } on ConvexException catch (e) {
      throw _humanize(e, fallback: 'Не удалось обновить избранное');
    }
  }

  Future<void> removeFavorite(String favoriteId) async {
    try {
      await _client.mutate('favorites/removeFavorite:default', {
        'favoriteId': favoriteId,
      });
    } on ConvexException catch (e) {
      throw _humanize(e, fallback: 'Не удалось обновить избранное');
    }
  }

  MealApiException _humanize(
    ConvexException e, {
    String fallback = 'Ошибка при анализе блюда',
  }) {
    final data = e.data;
    if (data is Map && data['kind'] == 'RateLimited') {
      return const MealApiException('Вы достигли дневного лимита функций ИИ.');
    }
    if (data is Map && data['code'] == 'FAVORITES_LIMIT') {
      return const MealApiException('В избранном может быть не больше 50 блюд');
    }
    return MealApiException(fallback);
  }
}

final mealApiProvider = Provider<MealApi>(
  (ref) => MealApi(ref.watch(convexClientProvider)),
);
