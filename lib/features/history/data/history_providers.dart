import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_providers.dart';
import '../../health/domain/blood_pressure.dart';
import '../../health/domain/glucose.dart';
import '../../health/domain/health_sync.dart';
import '../../home/domain/meal.dart';

/// Границы месяца в локальном времени. Ключ — 1-е число месяца.
class MonthBounds {
  MonthBounds(DateTime anyDay) : first = DateTime(anyDay.year, anyDay.month);

  final DateTime first;

  int get length => DateTime(first.year, first.month + 1, 0).day;

  DateTime day(int i) => DateTime(first.year, first.month, 1 + i);

  /// Начала всех суток месяца и конец месяца, в мс — формат бэкенда.
  List<int> get dayStartsMs => [
    for (var i = 0; i <= length; i++) day(i).millisecondsSinceEpoch,
  ];

  List<String> get dates => [for (var i = 0; i < length; i++) dateKey(day(i))];
}

List<List<T>> _perDay<T>(Object? v, T Function(Map) parse) => [
  for (final day in (v as List? ?? const []))
    [for (final r in day as List) parse(r as Map)],
];

AsyncValue<Object?> _query(Ref ref, String name, Map<String, Object> args) =>
    ref.watch(convexQueryProvider(ConvexQuery(name, args)));

/// Блюда месяца по дням, новые сверху.
final monthMealsProvider = Provider.autoDispose
    .family<AsyncValue<List<List<Meal>>>, DateTime>(
      (ref, month) => _query(ref, 'meals/getMonthMeals:default', {
        'dayStartsUtc': MonthBounds(month).dayStartsMs,
      }).whenData((v) => _perDay(v, Meal.fromJson)),
    );

final monthGlucoseProvider = Provider.autoDispose
    .family<AsyncValue<List<List<GlucoseReading>>>, DateTime>(
      (ref, month) => _query(ref, 'glucose/getMonthReadings:default', {
        'dayStartsUtc': MonthBounds(month).dayStartsMs,
      }).whenData((v) => _perDay(v, GlucoseReading.fromJson)),
    );

final monthBloodPressureProvider = Provider.autoDispose
    .family<AsyncValue<List<List<BloodPressureReading>>>, DateTime>(
      (ref, month) => _query(ref, 'bloodPressure/getMonthReadings:default', {
        'dayStartsUtc': MonthBounds(month).dayStartsMs,
      }).whenData((v) => _perDay(v, BloodPressureReading.fromJson)),
    );

final monthMovementProvider = Provider.autoDispose
    .family<AsyncValue<List<MovementDay?>>, DateTime>(
      (ref, month) =>
          _query(ref, 'movement/getMonthMovement:default', {
            'monthDates': MonthBounds(month).dates,
          }).whenData(
            (v) => [
              for (final d in v as List)
                d == null ? null : MovementDay.fromJson(d as Map),
            ],
          ),
    );
