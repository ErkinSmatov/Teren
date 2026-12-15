import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_auth_provider.dart';
import '../../../core/convex/convex_providers.dart';
import 'package:dartvex/dartvex.dart';

/// Запись веса из истории.
class WeightEntry {
  WeightEntry.fromJson(Map j)
    : weightKg = (j['weight'] as num).toDouble(),
      recordedAt = DateTime.fromMillisecondsSinceEpoch(
        (j['recordedAt'] as num).round(),
      );

  final double weightKg;
  final DateTime recordedAt;
}

/// История веса, старые записи первыми.
final weightHistoryProvider =
    Provider.autoDispose<AsyncValue<List<WeightEntry>>>(
      (ref) => ref
          .watch(
            convexQueryProvider(ConvexQuery('weights/getHistory:default', {})),
          )
          .whenData(
            (v) => [
              for (final e in v as List? ?? const [])
                WeightEntry.fromJson(e as Map),
            ],
          ),
    );

/// Имя как ввёл человек (без подстановки «Гость»).
final rawUserNameProvider = Provider.autoDispose<AsyncValue<String?>>(
  (ref) => ref
      .watch(
        convexQueryProvider(ConvexQuery('home/getCurrentUserRawName:default')),
      )
      .whenData((v) => v as String?),
);

class SettingsApi {
  SettingsApi(this._client);

  final ConvexClientWithAuth<ConvexAuthTokens> _client;

  Future<void> updateName(String name) =>
      _client.mutate('users/updateUserName:default', {'name': name});

  /// Меняет только переданные поля профиля.
  Future<void> updateProfile(Map<String, Object?> changes) =>
      _client.mutate('profiles/updateProfile:default', {'profile': changes});

  Future<Map<String, dynamic>> computeTargets(
    Map<String, Object?> args,
  ) async =>
      ((await _client.query('nutrition/computeNutritionTargets:default', args))
              as Map)
          .cast<String, dynamic>();

  /// Выход: сначала убираем пуш-токен, чтобы уведомления не шли
  /// на устройство после выхода. Ошибка тут выход не останавливает.
  Future<void> signOut() async {
    try {
      await _client.mutate('notifications/removePushToken:default', {});
    } catch (_) {}
    await _client.logout();
  }

  Future<void> deleteAccount() async {
    await _client.mutate('users/deleteUser:default', {});
    await _client.logout();
  }
}

final settingsApiProvider = Provider(
  (ref) => SettingsApi(ref.watch(convexClientProvider)),
);

/// Аргументы пересчёта целей из сохранённого профиля с новым весом.
Map<String, Object?> targetsArgsFrom(Map data, {double? weightKg}) => {
  for (final k in [
    'sex',
    'birthDate',
    'height',
    'activityLevel',
    'weeklyWorkouts',
    'training',
    'goal',
    'liftingExperience',
    'cardioExperience',
    'weightChangeRate',
  ])
    k: data[k],
  'weight': weightKg ?? data['weight'],
};
