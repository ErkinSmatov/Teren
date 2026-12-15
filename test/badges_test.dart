import 'package:flutter_test/flutter_test.dart';
import 'package:teren/features/badges/domain/badges.dart';

void main() {
  test('значок находится по типу и порогу', () {
    final b = EarnedBadge.fromJson({
      '_id': 'x',
      'type': 'streak',
      'threshold': 30.0,
      'earnedAt': 1789116360226.0,
    });
    expect(b.definition?.name, 'Месяц дисциплины');
  });

  test('старый порог без описания не ломает разбор', () {
    final b = EarnedBadge.fromJson({
      '_id': 'y',
      'type': 'mealCount',
      'threshold': 1,
      'earnedAt': 0,
    });
    expect(b.definition, isNull);
  });
}
