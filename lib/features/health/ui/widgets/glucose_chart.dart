import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/hourly_glucose.dart';

const _gap = 4.0;
const _radius = 4.0;
const _markerSize = 14.0;
const _markerColor = Color(0xFFC9F14C);
const _markerIcon = Color(0xFF151810);

/// Сахар по часам: 24 столбика, над часами с едой — значок вилки.
class GlucoseChart extends StatelessWidget {
  const GlucoseChart({
    super.key,
    required this.bars,
    required this.mealHours,
    this.height = 60,
  });

  final List<HourBar?> bars;
  final Set<int> mealHours;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final barWidth = (box.maxWidth - _gap * 23) / 24;
        double left(int hour) => hour * (barWidth + _gap);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mealHours.isNotEmpty)
              SizedBox(
                height: 20,
                child: Stack(
                  children: [
                    for (final h in mealHours)
                      Positioned(
                        left: left(h) + barWidth / 2 - _markerSize / 2,
                        bottom: 2,
                        child: Container(
                          width: _markerSize,
                          height: _markerSize,
                          decoration: const BoxDecoration(
                            color: _markerColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            LucideIcons.utensils,
                            size: 8,
                            color: _markerIcon,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            CustomPaint(
              size: Size(box.maxWidth, height),
              painter: _BarsPainter(
                bars: bars,
                barWidth: barWidth,
                track: c.secondary.withValues(alpha: 0.08),
                fill: c.foreground,
                alarm: c.destructive,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 16,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var h = 2; h < 24; h += 3)
                    Positioned(
                      // Последняя подпись упирается в правый край, иначе
                      // «24:00» вылезает за экран.
                      left: h == 23 ? null : left(h),
                      right: h == 23 ? 0 : null,
                      child: Text(
                        '${h + 1}:00',
                        style: AppTheme.numeric(
                          size: 12,
                          weight: FontWeight.w400,
                        ).copyWith(color: c.mutedForeground),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.bars,
    required this.barWidth,
    required this.track,
    required this.fill,
    required this.alarm,
  });

  final List<HourBar?> bars;
  final double barWidth;
  final Color track;
  final Color fill;
  final Color alarm;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final max = bars.fold(
      0.0,
      (m, b) => b != null && b.value > m ? b.value : m,
    );
    final trackPaint = Paint()..color = track;

    for (var hour = 0; hour < 24; hour++) {
      final x = hour * (barWidth + _gap);
      canvas.drawRRect(
        RRect.fromLTRBR(x, 0, x + barWidth, h, const Radius.circular(_radius)),
        trackPaint,
      );
      final bar = bars[hour];
      if (bar == null || max <= 0) continue;

      final barHeight = (bar.value / max * h).clamp(_radius * 2, h);
      final rect = Rect.fromLTWH(x, h - barHeight, barWidth, barHeight);
      final opacity = bar.measured ? 1.0 : 0.5;
      final base = fill.withValues(alpha: opacity);
      final paint = Paint();
      if (bar.outOfRange) {
        // Вне нормы: верх столбика краснеет.
        paint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            alarm.withValues(alpha: opacity),
            base,
            base,
          ],
          stops: const [0, 0.35, 1],
        ).createShader(rect);
      } else {
        paint.color = base;
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(_radius)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.bars != bars ||
      old.barWidth != barWidth ||
      old.fill != fill ||
      old.track != track;
}
