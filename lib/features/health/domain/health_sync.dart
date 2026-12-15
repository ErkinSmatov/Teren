import 'glucose.dart';

/// Активность за сутки, как её хранит бэкенд (`movement/syncDays`).
class MovementDay {
  const MovementDay({
    required this.date,
    required this.steps,
    required this.activeEnergyKcal,
    required this.distanceMeters,
  });

  /// Локальная дата «2026-12-15».
  final String date;
  final int steps;
  final int activeEnergyKcal;
  final int distanceMeters;

  factory MovementDay.fromJson(Map json) => MovementDay(
    date: json['date'] as String,
    steps: (json['steps'] as num).round(),
    activeEnergyKcal: (json['activeEnergyKcal'] as num).round(),
    distanceMeters: (json['distanceMeters'] as num).round(),
  );

  Map<String, Object> toJson() => {
    'date': date,
    'steps': steps.toDouble(),
    'activeEnergyKcal': activeEnergyKcal.toDouble(),
    'distanceMeters': distanceMeters.toDouble(),
  };
}

enum MovementKind { steps, energy, distance }

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

int _clean(double v) => v.isFinite && v > 0 ? v.round() : 0;

/// Склеивает суточные суммы трёх типов в дни, по возрастанию даты.
List<MovementDay> mergeMovement(
  List<({DateTime date, MovementKind kind, double value})> points,
) {
  final byDate = <String, Map<MovementKind, int>>{};
  for (final p in points) {
    final day = byDate.putIfAbsent(dateKey(p.date), () => {});
    day[p.kind] = (day[p.kind] ?? 0) + _clean(p.value);
  }
  final keys = byDate.keys.toList()..sort();
  return [
    for (final k in keys)
      MovementDay(
        date: k,
        steps: byDate[k]![MovementKind.steps] ?? 0,
        activeEnergyKcal: byDate[k]![MovementKind.energy] ?? 0,
        distanceMeters: byDate[k]![MovementKind.distance] ?? 0,
      ),
  ];
}

/// Показание глюкозы из Apple Health / Health Connect.
class HealthGlucoseSample {
  const HealthGlucoseSample({
    required this.value,
    required this.unit,
    required this.recordedAt,
    required this.externalId,
  });

  final double value;
  final GlucoseUnit unit;
  final DateTime recordedAt;

  /// UUID HealthKit или «hc:» + id записи Health Connect: по нему
  /// сервер отбрасывает повторы.
  final String externalId;

  Map<String, Object> toJson() => {
    'value': value,
    'unit': unit.api,
    'recordedAt': recordedAt.millisecondsSinceEpoch.toDouble(),
    'externalId': externalId,
  };
}

double roundGlucose(double v, GlucoseUnit unit) =>
    unit == GlucoseUnit.mmol ? (v * 10).round() / 10 : v.roundToDouble();

/// Сколько дней активности отправлять за раз: неделя и вчерашний хвост.
const movementSyncDays = 8;
const glucoseBatchSize = 200;
const _maxLookback = Duration(days: 30);

/// Перекрытие на сутки — страховка от опоздавших записей сенсора.
const _overlap = Duration(days: 1);

/// С какого момента забирать глюкозу: max(прошлый раз − сутки, 30 дней назад).
DateTime glucoseSince(DateTime? lastSync, DateTime now) {
  final floor = now.subtract(_maxLookback);
  if (lastSync == null || lastSync.isAfter(now)) return floor;
  final since = lastSync.subtract(_overlap);
  return since.isAfter(floor) ? since : floor;
}

/// Убирает недопустимые значения и повторы, режет на пачки.
List<List<HealthGlucoseSample>> glucoseBatches(
  List<HealthGlucoseSample> samples, [
  int size = glucoseBatchSize,
]) {
  final seen = <String>{};
  final clean = [
    for (final s in samples)
      if (s.unit.isValid(s.value) &&
          s.recordedAt.millisecondsSinceEpoch > 0 &&
          seen.add(s.externalId))
        s,
  ];
  return [
    for (var i = 0; i < clean.length; i += size)
      clean.sublist(i, i + size > clean.length ? clean.length : i + size),
  ];
}
