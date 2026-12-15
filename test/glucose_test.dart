import 'package:flutter_test/flutter_test.dart';
import 'package:teren/features/health/domain/blood_pressure.dart';
import 'package:teren/features/health/domain/glucose.dart';
import 'package:teren/features/health/domain/hourly_glucose.dart';
import 'package:teren/features/home/domain/meal.dart';

GlucoseReading reading(double v, DateTime at, {GlucoseContext? ctx}) =>
    GlucoseReading(
      id: '$v-$at',
      value: v,
      unit: GlucoseUnit.mmol,
      recordedAt: at,
      context: ctx,
    );

void main() {
  test('диапазоны зависят от контекста и единицы', () {
    expect(
      isGlucoseOutOfRange(9, GlucoseUnit.mmol, GlucoseContext.afterMeal),
      false,
    );
    expect(
      isGlucoseOutOfRange(9, GlucoseUnit.mmol, GlucoseContext.fasting),
      true,
    );
    expect(isGlucoseOutOfRange(150, GlucoseUnit.mg, null), true);
    expect(isGlucoseOutOfRange(100, GlucoseUnit.mg, null), false);
  });

  test('формат: запятая для ммоль, целое для мг', () {
    expect(formatGlucose(5.46, GlucoseUnit.mmol), '5,5');
    expect(formatGlucose(97.6, GlucoseUnit.mg), '98');
  });

  test('проверка давления', () {
    expect(bloodPressureError(120, 80, 70), isNull);
    expect(bloodPressureError(80, 90, null), isNotNull);
    expect(bloodPressureError(120, 80, 300), isNotNull);
  });

  test('без углеводов оценки нет, после еды — выше базы', () {
    final now = DateTime(2026, 12, 15, 13);
    expect(GlucoseModel.estimate(const [], const [], now), isNull);
    final meal = Meal.fromJson({
      '_id': 'm',
      'status': 'done',
      'name': 'Каша',
      '_creationTime': now
          .subtract(const Duration(hours: 1))
          .millisecondsSinceEpoch
          .toDouble(),
      'totalMacros': {'calories': 300, 'protein': 10, 'fat': 5, 'carbs': 50},
      'totalNutrients': {
        'carbs': {'total': 50, 'sugar': 5, 'fiber': 5},
      },
    });
    final e = GlucoseModel.estimate([meal], const [], now)!;
    expect(e.unit, GlucoseUnit.mmol);
    expect(e.value, greaterThan(5.5));
  });

  test('часы без показаний продолжают последнее, будущие пусты', () {
    final day = DateTime(2026, 12, 15);
    final bars = hourlyGlucose(
      dayStart: day,
      readings: [reading(6, DateTime(2026, 12, 15, 8, 10))],
      meals: const [],
      baseline: const [],
      now: DateTime(2026, 12, 15, 11, 30),
    );
    expect(bars[7], isNull);
    expect(bars[8]!.measured, true);
    expect(bars[10]!.measured, false);
    expect(bars[10]!.value, 6);
    expect(bars[12], isNull);
  });
}
