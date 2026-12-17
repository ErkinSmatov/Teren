import 'package:flutter_test/flutter_test.dart';
import 'package:teren/features/meal/domain/backfill.dart';

void main() {
  final now = DateTime(2026, 12, 17, 10, 30);

  test('прошлый день — запись задним числом, сегодня и будущее — нет', () {
    expect(
      pastDayToAdd(DateTime(2026, 12, 15, 23), now),
      DateTime(2026, 12, 15),
    );
    expect(pastDayToAdd(DateTime(2026, 12, 17), now), isNull);
    expect(pastDayToAdd(DateTime(2026, 12, 19), now), isNull);
  });

  test('время блюда', () {
    expect(
      buildEatenAt(DateTime(2026, 12, 15), MealSlot.dinner.hour, 15),
      DateTime(2026, 12, 15, 20, 15),
    );
    expect(
      defaultBarcodeEatenAt(DateTime(2026, 12, 15), now),
      DateTime(2026, 12, 15, 10, 30),
    );
  });
}
