import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/data/home_providers.dart';

/// Приём пищи для записи задним числом. Часы — как у напоминаний о еде.
enum MealSlot {
  breakfast('Завтрак', 9),
  lunch('Обед', 14),
  dinner('Ужин', 20);

  const MealSlot(this.label, this.hour);
  final String label;
  final int hour;
}

DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Время блюда в выбранный прошлый день.
DateTime buildEatenAt(DateTime day, int hour, int minute) =>
    DateTime(day.year, day.month, day.day, hour, minute);

/// Штрихкод в прошлый день: текущее время суток, но не позже «сейчас».
DateTime defaultBarcodeEatenAt(DateTime day, DateTime now) {
  final at = buildEatenAt(day, now.hour, now.minute);
  return at.isAfter(now) ? now : at;
}

/// День, в который добавляется блюдо, если это не сегодня.
/// Берётся из выбранного дня на главной; будущие дни не допускаются.
/// null — записываем «сейчас», как обычно.
DateTime? pastDayToAdd(DateTime selected, DateTime now) {
  final day = _dayOf(selected);
  return day.isBefore(_dayOf(now)) ? day : null;
}

final addMealPastDayProvider = Provider<DateTime?>((ref) {
  final week = ref.watch(weekBoundsProvider);
  final index = ref.watch(selectedDayProvider);
  return pastDayToAdd(week.day(index), DateTime.now());
});
