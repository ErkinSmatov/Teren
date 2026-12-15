import 'package:dartvex/dartvex.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_auth_provider.dart';
import '../../../core/convex/convex_providers.dart';
import '../../home/data/home_providers.dart';
import '../domain/blood_pressure.dart';
import '../domain/glucose.dart';
import '../domain/health_sync.dart';

List<List<T>> _week<T>(Object? value, T Function(Map) parse) => [
  for (final day in (value as List? ?? const []))
    [for (final r in day as List) parse(r as Map)],
];

/// Показания сахара за текущую неделю: 7 списков, новые сверху.
final weekGlucoseProvider = Provider<AsyncValue<List<List<GlucoseReading>>>>((
  ref,
) {
  final week = ref.watch(weekBoundsProvider);
  return ref
      .watch(
        convexQueryProvider(
          ConvexQuery('glucose/getWeekReadings:default', {
            'dayStartsUtc': week.dayStartsMs,
          }),
        ),
      )
      .whenData((v) => _week(v, GlucoseReading.fromJson));
});

/// Давление за текущую неделю: 7 списков, новые сверху.
final weekBloodPressureProvider =
    Provider<AsyncValue<List<List<BloodPressureReading>>>>((ref) {
      final week = ref.watch(weekBoundsProvider);
      return ref
          .watch(
            convexQueryProvider(
              ConvexQuery('bloodPressure/getWeekReadings:default', {
                'dayStartsUtc': week.dayStartsMs,
              }),
            ),
          )
          .whenData((v) => _week(v, BloodPressureReading.fromJson));
    });

/// Весь журнал сахара, новые сверху.
final allGlucoseProvider =
    Provider.autoDispose<AsyncValue<List<GlucoseReading>>>(
      (ref) => ref
          .watch(
            convexQueryProvider(ConvexQuery('glucose/getAllReadings:default')),
          )
          .whenData(
            (v) => [
              for (final r in v as List) GlucoseReading.fromJson(r as Map),
            ],
          ),
    );

/// Весь журнал давления, новые сверху.
final allBloodPressureProvider =
    Provider.autoDispose<AsyncValue<List<BloodPressureReading>>>(
      (ref) => ref
          .watch(
            convexQueryProvider(
              ConvexQuery('bloodPressure/getAllReadings:default'),
            ),
          )
          .whenData(
            (v) => [
              for (final r in v as List)
                BloodPressureReading.fromJson(r as Map),
            ],
          ),
    );

/// Единица последнего ручного показания — её и предлагаем при вводе.
final lastGlucoseUnitProvider = Provider.autoDispose<GlucoseUnit?>((ref) {
  final v = ref
      .watch(
        convexQueryProvider(ConvexQuery('glucose/getLastManualUnit:default')),
      )
      .value;
  return v == null ? null : GlucoseUnit.fromApi(v);
});

class HealthApi {
  HealthApi(this._client);

  final ConvexClientWithAuth<ConvexAuthTokens> _client;

  Future<void> addGlucose(
    double value,
    GlucoseUnit unit,
    GlucoseContext? context,
  ) => _client.mutate('glucose/createReading:default', {
    'value': value,
    'unit': unit.api,
    'context': ?context?.api,
  });

  Future<void> deleteGlucose(String id) =>
      _client.mutate('glucose/deleteReading:default', {'readingId': id});

  Future<void> addBloodPressure({
    required int systolic,
    required int diastolic,
    int? pulse,
    DateTime? recordedAt,
  }) => _client.mutate('bloodPressure/createReading:default', {
    'systolic': systolic.toDouble(),
    'diastolic': diastolic.toDouble(),
    'pulse': ?pulse?.toDouble(),
    if (recordedAt != null)
      'recordedAt': recordedAt.millisecondsSinceEpoch.toDouble(),
  });

  Future<void> deleteBloodPressure(String id) =>
      _client.mutate('bloodPressure/deleteReading:default', {'readingId': id});

  Future<GlucoseUnit?> lastManualGlucoseUnit() async {
    final v = await _client.query('glucose/getLastManualUnit:default');
    return v == null ? null : GlucoseUnit.fromApi(v);
  }

  Future<void> syncMovement(List<MovementDay> days) =>
      _client.mutate('movement/syncDays:default', {
        'days': [for (final d in days) d.toJson()],
      });

  /// Возвращает, сколько показаний сервер принял (повторы отброшены).
  Future<int> importGlucose(
    String source,
    List<HealthGlucoseSample> batch,
  ) async {
    final added = await _client.mutate(
      'glucose/importGlucoseReadings:default',
      {
        'source': source,
        'readings': [for (final s in batch) s.toJson()],
      },
    );
    return (added as num?)?.toInt() ?? 0;
  }
}

final healthApiProvider = Provider<HealthApi>(
  (ref) => HealthApi(ref.watch(convexClientProvider)),
);

/// Активность по дням текущей недели; null — за день нет данных.
final weekMovementProvider = Provider<AsyncValue<List<MovementDay?>>>((ref) {
  final week = ref.watch(weekBoundsProvider);
  return ref
      .watch(
        convexQueryProvider(
          ConvexQuery('movement/getWeekMovement:default', {
            'weekDates': [for (var i = 0; i < 7; i++) dateKey(week.day(i))],
          }),
        ),
      )
      .whenData(
        (v) => [
          for (final d in v as List)
            d == null ? null : MovementDay.fromJson(d as Map),
        ],
      );
});
