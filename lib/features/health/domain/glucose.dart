import '../../home/domain/meal.dart';

/// Единица глюкометра. Значения enum совпадают с бэкендом.
enum GlucoseUnit {
  mmol('mmol/L', 'ммоль/л', 1.1, 33.3),
  mg('mg/dL', 'мг/дл', 20, 600);

  const GlucoseUnit(this.api, this.label, this.min, this.max);

  final String api;
  final String label;

  /// Допустимый диапазон ввода (как проверяет бэкенд).
  final double min;
  final double max;

  static GlucoseUnit fromApi(Object? v) => v == 'mg/dL' ? mg : mmol;

  bool isValid(double v) => v.isFinite && v >= min && v <= max;
}

/// 1 ммоль/л глюкозы = 18 мг/дл.
const mgPerMmol = 18.0;

double toMmol(double value, GlucoseUnit unit) =>
    unit == GlucoseUnit.mg ? value / mgPerMmol : value;

double fromMmol(double mmol, GlucoseUnit unit) =>
    unit == GlucoseUnit.mg ? mmol * mgPerMmol : mmol;

/// «5,4» для ммоль/л, «97» для мг/дл.
String formatGlucose(double value, GlucoseUnit unit) => unit == GlucoseUnit.mmol
    ? ((value * 10).round() / 10).toString().replaceAll('.', ',')
    : value.round().toString();

/// Когда измеряли. Значения совпадают с бэкендом.
enum GlucoseContext {
  fasting('fasting', 'Натощак', 4.4, 7.2),
  beforeMeal('beforeMeal', 'До еды', 4.4, 7.2),
  afterMeal('afterMeal', 'После еды', 3.9, 10.0),
  random('random', 'В любое время', 3.9, 7.8);

  const GlucoseContext(this.api, this.label, this.lowMmol, this.highMmol);

  final String api;
  final String label;

  /// Целевой диапазон, ммоль/л (по рекомендациям ADA).
  final double lowMmol;
  final double highMmol;

  static GlucoseContext? fromApi(Object? v) {
    for (final c in values) {
      if (c.api == v) return c;
    }
    return null;
  }
}

/// Вне целевого диапазона. Без контекста считаем «в любое время».
bool isGlucoseOutOfRange(
  double value,
  GlucoseUnit unit,
  GlucoseContext? context,
) {
  final c = context ?? GlucoseContext.random;
  // Диапазоны мг/дл у ADA округлены, а не пересчитаны: держим их отдельно.
  final (low, high) = unit == GlucoseUnit.mmol
      ? (c.lowMmol, c.highMmol)
      : switch (c) {
          GlucoseContext.fasting || GlucoseContext.beforeMeal => (80.0, 130.0),
          GlucoseContext.afterMeal => (70.0, 180.0),
          GlucoseContext.random => (70.0, 140.0),
        };
  return value < low || value > high;
}

enum GlucoseSource { manual, healthkit, healthconnect }

class GlucoseReading {
  const GlucoseReading({
    required this.id,
    required this.value,
    required this.unit,
    required this.recordedAt,
    this.context,
    this.source = GlucoseSource.manual,
  });

  final String id;
  final double value;
  final GlucoseUnit unit;
  final DateTime recordedAt;
  final GlucoseContext? context;
  final GlucoseSource source;

  bool get outOfRange => isGlucoseOutOfRange(value, unit, context);

  factory GlucoseReading.fromJson(Map json) => GlucoseReading(
    id: json['_id'] as String? ?? '',
    value: (json['value'] as num).toDouble(),
    unit: GlucoseUnit.fromApi(json['unit']),
    recordedAt: DateTime.fromMillisecondsSinceEpoch(
      (json['recordedAt'] as num).round(),
    ),
    context: GlucoseContext.fromApi(json['context']),
    source: switch (json['source']) {
      'healthkit' => GlucoseSource.healthkit,
      'healthconnect' => GlucoseSource.healthconnect,
      _ => GlucoseSource.manual,
    },
  );
}

/// Примерная глюкоза по съеденному: «~6,1». Не измерение — подсказка,
/// пока человек не ввёл показание.
class GlucoseEstimate {
  const GlucoseEstimate(this.value, this.unit);

  final double value;
  final GlucoseUnit unit;
}

/// Простая модель: каждый приём пищи с углеводами даёт подъём,
/// который растёт час после еды и сходит на нет к трём часам.
/// Высота подъёма — гликемическая нагрузка: углеводы × примерный
/// гликемический индекс (сахар его повышает, клетчатка снижает).
/// База — среднее показаний натощак и до еды за две недели,
/// без них 5,5 ммоль/л.
abstract final class GlucoseModel {
  static const _baseMmol = 5.5;
  static const _riseMinutes = 60;
  static const _effectMinutes = 180;
  static const _mmolPerLoad = 0.055;
  static const _baseWindow = Duration(days: 14);
  static const _unitWindow = Duration(days: 30);

  /// Единица — как в последнем показании за месяц.
  static GlucoseUnit unitFor(List<GlucoseReading> readings, DateTime at) {
    GlucoseReading? latest;
    for (final r in readings) {
      if (at.difference(r.recordedAt) > _unitWindow) continue;
      if (latest == null || r.recordedAt.isAfter(latest.recordedAt)) {
        latest = r;
      }
    }
    return latest?.unit ?? GlucoseUnit.mmol;
  }

  static double baseMmol(List<GlucoseReading> readings, DateTime at) {
    final fasting = [
      for (final r in readings)
        if ((r.context == GlucoseContext.fasting ||
                r.context == GlucoseContext.beforeMeal) &&
            at.difference(r.recordedAt) <= _baseWindow)
          toMmol(r.value, r.unit),
    ];
    if (fasting.isEmpty) return _baseMmol;
    return fasting.reduce((a, b) => a + b) / fasting.length;
  }

  /// Гликемическая нагрузка блюда с учётом времени после еды.
  static double _load(Meal meal, DateTime at) {
    final total = meal.nutrients.grams('carbs', 'total');
    if (total <= 0) return 0;
    final minutes = at.difference(meal.time).inSeconds / 60;
    if (minutes < 0 || minutes >= _effectMinutes) return 0;

    final sugarShare = meal.nutrients.grams('carbs', 'sugar') / total;
    final fiberShare = meal.nutrients.grams('carbs', 'fiber') / total;
    final gi = (35 + 55 * sugarShare - 25 * fiberShare).clamp(15.0, 100.0);
    final curve = minutes <= _riseMinutes
        ? minutes / _riseMinutes
        : 1 - (minutes - _riseMinutes) / (_effectMinutes - _riseMinutes);
    return gi * total / 100 * curve;
  }

  /// Оценка на момент [at]. null — за последние 3 часа углеводов не было.
  static GlucoseEstimate? estimate(
    List<Meal> meals,
    List<GlucoseReading> readings,
    DateTime at,
  ) {
    final load = meals.fold(0.0, (sum, m) => sum + _load(m, at));
    if (load <= 0) return null;
    final unit = unitFor(readings, at);
    final mmol = baseMmol(readings, at) + load * _mmolPerLoad;
    final value = fromMmol(mmol, unit);
    return GlucoseEstimate(
      unit == GlucoseUnit.mmol
          ? (value * 10).round() / 10
          : value.roundToDouble(),
      unit,
    );
  }
}
