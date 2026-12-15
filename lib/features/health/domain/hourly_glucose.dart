import '../../home/domain/meal.dart';
import 'glucose.dart';

/// Столбик часа на графике сахара.
class HourBar {
  const HourBar(this.value, {required this.measured, required this.outOfRange});

  final double value;

  /// Есть настоящее показание в этом часе. Иначе столбик — либо
  /// последнее показание, перенесённое вперёд, либо оценка по еде;
  /// такие рисуем бледнее.
  final bool measured;
  final bool outOfRange;
}

/// 24 столбика дня, начинающегося в [dayStart]. Час без показаний
/// продолжает последнее показание этого дня, а если его нет — берёт
/// оценку по еде. Будущие часы пустые.
List<HourBar?> hourlyGlucose({
  required DateTime dayStart,
  required List<GlucoseReading> readings,
  required List<Meal> meals,
  required List<GlucoseReading> baseline,
  required DateTime now,
}) {
  final byHour = List.generate(24, (_) => <GlucoseReading>[]);
  for (final r in readings) {
    byHour[r.recordedAt.hour].add(r);
  }
  final sorted = [...readings]
    ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  final dayEnd = DateTime(dayStart.year, dayStart.month, dayStart.day + 1);
  final horizon = now.isBefore(dayEnd) ? now : dayEnd;

  return List.generate(24, (hour) {
    final inHour = byHour[hour];
    if (inHour.isNotEmpty) {
      final avg = inHour.fold(0.0, (s, r) => s + r.value) / inHour.length;
      return HourBar(
        avg,
        measured: true,
        outOfRange: inHour.any((r) => r.outOfRange),
      );
    }

    final start = DateTime(dayStart.year, dayStart.month, dayStart.day, hour);
    if (!start.isBefore(horizon)) return null;
    final end = start.add(const Duration(hours: 1));

    GlucoseReading? previous;
    for (final r in sorted) {
      if (!r.recordedAt.isBefore(start)) break;
      previous = r;
    }
    if (previous != null) {
      return HourBar(
        previous.value,
        measured: false,
        outOfRange: previous.outOfRange,
      );
    }

    final eaten = [
      for (final m in meals)
        if (m.time.isBefore(end)) m,
    ];
    if (eaten.isEmpty) return null;
    final estimate = GlucoseModel.estimate(eaten, baseline, end);
    if (estimate == null) return null;
    return HourBar(
      estimate.value,
      measured: false,
      outOfRange: isGlucoseOutOfRange(
        estimate.value,
        estimate.unit,
        GlucoseContext.afterMeal,
      ),
    );
  });
}
