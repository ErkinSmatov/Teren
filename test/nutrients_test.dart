import 'package:flutter_test/flutter_test.dart';
import 'package:teren/features/meal/domain/nutrients.dart';

void main() {
  final a = Nutrients.fromJson({
    'carbs': {'total': 10, 'fiber': 2},
    'minerals': {'sodium': 0.5},
  });
  final b = Nutrients.fromJson({
    'carbs': {'total': 5},
    'vitamins': {'c': 0.01},
  });

  test('sum adds per metric and keeps missing ones', () {
    final s = Nutrients.sum([a, b]);
    expect(s.grams('carbs', 'total'), 15);
    expect(s.grams('carbs', 'fiber'), 2);
    expect(s.grams('vitamins', 'c'), 0.01);
    expect(s.grams('fats', 'total'), 0);
  });

  test('scale multiplies every metric', () {
    final s = a.scale(2.5);
    expect(s.grams('carbs', 'total'), 25);
    expect(s.grams('minerals', 'sodium'), 1.25);
  });

  test('bad json gives empty', () {
    expect(Nutrients.fromJson(null).grams('carbs', 'total'), 0);
    expect(Nutrients.fromJson({'carbs': 'x'}).grams('carbs', 'total'), 0);
  });

  test('every metric key exists in the backend schema', () {
    const schema = {
      'carbs': {'total', 'net', 'fiber', 'sugar'},
      'fats': {
        'total',
        'saturated',
        'monounsaturated',
        'polyunsaturated',
        'trans',
        'cholesterol',
      },
      'protein': {'total', 'leucine', 'isoleucine', 'valine', 'tryptophan'},
      'vitamins': {'a', 'b12', 'b9', 'c', 'd', 'e', 'k'},
      'minerals': {
        'sodium',
        'potassium',
        'magnesium',
        'calcium',
        'iron',
        'zinc',
      },
      'other': {'water', 'caffeine', 'alcohol'},
    };
    for (final g in nutrientGroups) {
      expect(schema[g.key], isNotNull, reason: g.key);
      expect(
        g.metrics.map((m) => m.key).toSet(),
        schema[g.key],
        reason: g.key,
      );
    }
  });
}
