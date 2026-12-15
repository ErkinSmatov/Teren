import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/glow_card.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../../../shared/widgets/warning_badge.dart';
import '../../../home/domain/meal.dart';
import '../../../home/ui/widgets/home_empty_state.dart';
import '../../domain/glucose.dart';
import '../../domain/hourly_glucose.dart';
import 'glucose_chart.dart';
import 'section_header.dart';

/// Блок «Сахар» на главной: график по часам, текущее значение
/// и среднее за неделю, минимум и максимум дня.
class GlucoseSummary extends StatelessWidget {
  const GlucoseSummary({
    super.key,
    required this.day,
    required this.readings,
    required this.weekReadings,
    required this.meals,
    this.onOpenLog,
    this.onAdd,
  });

  final DateTime day;

  /// Показания выбранного дня, новые сверху.
  final List<GlucoseReading> readings;

  /// Все показания недели: для среднего и для базы оценки по еде.
  final List<GlucoseReading> weekReadings;
  final List<Meal> meals;
  final VoidCallback? onOpenLog;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday =
        day.year == now.year && day.month == now.month && day.day == now.day;
    final estimate = isToday
        ? GlucoseModel.estimate(meals, weekReadings, now)
        : null;
    final hasContent = readings.isNotEmpty || estimate != null;

    final outOfRange = readings.isNotEmpty
        ? readings.any((r) => r.outOfRange)
        : estimate != null &&
              isGlucoseOutOfRange(
                estimate.value,
                estimate.unit,
                GlucoseContext.afterMeal,
              );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        if (hasContent)
          GlucoseChart(
            bars: hourlyGlucose(
              dayStart: day,
              readings: readings,
              meals: meals,
              baseline: weekReadings,
              now: now,
            ),
            mealHours: {for (final m in meals) m.time.hour},
          )
        else
          HomeEmptyState(
            text: onAdd == null
                ? 'Пока нет показаний'
                : 'Добавьте показание, чтобы увидеть его здесь…',
            onTap: onAdd,
          ),
        if (outOfRange)
          WarningBadge(text: 'Глюкоза вне нормы', color: context.colors.red),
        _CurrentCard(
          current: readings.isNotEmpty
              ? (readings.first.value, readings.first.unit, false)
              : estimate != null
              ? (estimate.value, estimate.unit, true)
              : null,
          week: weekReadings,
        ),
        if (readings.isNotEmpty)
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: _RangeTile(
                  label: 'Низкий',
                  value: readings.map((r) => r.value).reduce(math.min),
                  unit: readings.first.unit,
                  high: false,
                ),
              ),
              Expanded(
                child: _RangeTile(
                  label: 'Высокий',
                  value: readings.map((r) => r.value).reduce(math.max),
                  unit: readings.first.unit,
                  high: true,
                ),
              ),
            ],
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: 'Сахар', onAll: onOpenLog),
        Pressable(label: 'Журнал сахара', onTap: onOpenLog, child: content),
      ],
    );
  }
}

/// Карточка «Глюкоза»: последнее значение крупно (или оценка «~»)
/// и среднее за неделю со шкалой «где среднее между минимумом и максимумом».
class _CurrentCard extends StatelessWidget {
  const _CurrentCard({required this.current, required this.week});

  final (double value, GlucoseUnit unit, bool estimated)? current;
  final List<GlucoseReading> week;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = c.foreground.withValues(alpha: 0.65);
    final unit = current?.$2 ?? GlucoseUnit.mmol;

    final mmol = [for (final r in week) toMmol(r.value, r.unit)];
    double? average;
    double? marker;
    if (mmol.isNotEmpty) {
      average = mmol.reduce((a, b) => a + b) / mmol.length;
      final lo = mmol.reduce(math.min);
      final hi = mmol.reduce(math.max);
      marker = hi > lo ? ((average - lo) / (hi - lo)).clamp(0.0, 1.0) : 0.5;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF481534), Color(0xFFBE427D), Color(0xFFC1A4BD)]
              : [const Color(0x59BE427D), const Color(0x47C1A4BD), c.base],
          stops: dark ? const [0.0667, 0.5024, 1] : const [0, 0.55, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 20,
        children: [
          const Text(
            'Глюкоза',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      current == null
                          ? '—'
                          : '${current!.$3 ? '~' : ''}'
                                '${formatGlucose(current!.$1, current!.$2)}',
                      style: AppTheme.numeric(
                        size: 60,
                        weight: FontWeight.w400,
                      ).copyWith(height: 64 / 60),
                    ),
                    Text(
                      current == null
                          ? ''
                          : current!.$3
                          ? '${unit.label}, примерно по еде'
                          : unit.label,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 4,
                children: [
                  _TrendScale(marker: marker),
                  Text(
                    average == null
                        ? '—'
                        : formatGlucose(fromMmol(average, unit), unit),
                    style: AppTheme.numeric(size: 20),
                  ),
                  Text(
                    'сред/нед',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 14 рисок и акцентная метка на доле [marker] (0 — минимум недели,
/// 1 — максимум).
class _TrendScale extends StatelessWidget {
  const _TrendScale({required this.marker});

  final double? marker;

  static const _width = 72.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: _width,
      height: 40,
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 14; i++)
                Container(
                  width: 2,
                  height: 20,
                  decoration: BoxDecoration(
                    color: c.foreground.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
            ],
          ),
          if (marker != null)
            Positioned(
              left: marker! * (_width - 4),
              bottom: 0,
              child: Column(
                children: [
                  CustomPaint(
                    size: const Size(4, 4),
                    painter: _CaretPainter(c.accentText),
                  ),
                  Container(
                    width: 2,
                    height: 22,
                    decoration: BoxDecoration(
                      color: c.accentText,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CaretPainter extends CustomPainter {
  _CaretPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CaretPainter old) => old.color != color;
}

class _RangeTile extends StatelessWidget {
  const _RangeTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.high,
  });

  final String label;
  final double value;
  final GlucoseUnit unit;
  final bool high;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GlowCard(
      darkGlow: high ? const Color(0xFFB84244) : const Color(0xFF869781),
      lightGlow: high ? const Color(0x47B84244) : const Color(0x47869781),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  high ? LucideIcons.arrowUpRight : LucideIcons.arrowDownRight,
                  size: 16,
                  color: c.foreground.withValues(alpha: 0.6),
                ),
              ],
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatGlucose(value, unit),
                    style: AppTheme.numeric(size: 20, weight: FontWeight.w500),
                  ),
                  TextSpan(
                    text: ' ${unit.label}',
                    style: AppTheme.numeric(
                      size: 12,
                      weight: FontWeight.w400,
                    ).copyWith(color: c.foreground.withValues(alpha: 0.45)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
