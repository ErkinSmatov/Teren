import 'package:flutter_test/flutter_test.dart';
import 'package:teren/features/health/domain/glucose.dart';
import 'package:teren/features/health/domain/health_sync.dart';

HealthGlucoseSample sample(double v, String id) => HealthGlucoseSample(
  value: v,
  unit: GlucoseUnit.mmol,
  recordedAt: DateTime(2026, 12, 15, 8),
  externalId: id,
);

void main() {
  test('суточные суммы склеиваются в дни по возрастанию', () {
    final days = mergeMovement([
      (date: DateTime(2026, 12, 15), kind: MovementKind.steps, value: 5400.6),
      (date: DateTime(2026, 12, 14), kind: MovementKind.distance, value: 3200),
      (date: DateTime(2026, 12, 15), kind: MovementKind.energy, value: -3),
    ]);
    expect(days.map((d) => d.date), ['2026-12-14', '2026-12-15']);
    expect(days[1].steps, 5401);
    expect(days[1].activeEnergyKcal, 0);
    expect(days[0].distanceMeters, 3200);
  });

  test('окно глюкозы: сутки назад от прошлого раза, но не глубже 30 дней', () {
    final now = DateTime(2026, 12, 15, 12);
    expect(glucoseSince(null, now), DateTime(2026, 11, 15, 12));
    expect(
      glucoseSince(DateTime(2026, 12, 14, 12), now),
      DateTime(2026, 12, 13, 12),
    );
    expect(glucoseSince(DateTime(2025, 1, 1), now), DateTime(2026, 11, 15, 12));
  });

  test('пачки без повторов и недопустимых значений', () {
    final batches = glucoseBatches([
      sample(5.5, 'a'),
      sample(5.5, 'a'),
      sample(0.2, 'b'),
      sample(6.1, 'c'),
      sample(7.0, 'd'),
    ], 2);
    expect(batches.map((b) => b.map((s) => s.externalId).toList()), [
      ['a', 'c'],
      ['d'],
    ]);
  });
}
