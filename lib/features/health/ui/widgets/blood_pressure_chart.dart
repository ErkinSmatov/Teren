import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/blood_pressure.dart';

const systolicColor = Color(0xFF8979FF);
const diastolicColor = Color(0xFFFF8A65);

const _labelsWidth = 28.0;
const _pad = 10;

String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Две плавные линии: верхнее и нижнее давление по времени.
/// Меньше двух показаний — линии не построить, ничего не рисуем.
class BloodPressureChart extends StatelessWidget {
  const BloodPressureChart({
    super.key,
    required this.readings,
    this.height = 120,
  });

  final List<BloodPressureReading> readings;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (readings.length < 2) return const SizedBox.shrink();
    final c = context.colors;
    final sorted = [...readings]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final values = [
      for (final r in sorted) ...[r.systolic, r.diastolic],
    ];
    final lo = values.reduce(math.min) - _pad;
    final hi = values.reduce(math.max) + _pad;
    final labelStyle = AppTheme.numeric(
      size: 12,
      weight: FontWeight.w400,
    ).copyWith(color: c.mutedForeground);

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth - _labelsWidth;
        final step = width / (sorted.length - 1);
        final every = math.max((sorted.length - 1) ~/ 3, 1);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: height,
              child: Row(
                children: [
                  SizedBox(
                    width: _labelsWidth,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$hi', style: labelStyle),
                        Text('${((hi + lo) / 2).round()}', style: labelStyle),
                        Text('$lo', style: labelStyle),
                      ],
                    ),
                  ),
                  CustomPaint(
                    size: Size(width, height),
                    painter: _LinesPainter(
                      readings: sorted,
                      lo: lo.toDouble(),
                      hi: hi.toDouble(),
                      grid: c.foreground.withValues(alpha: 0.08),
                      dotBorder: c.base,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 16,
              child: Stack(
                children: [
                  for (var i = 0; i < sorted.length; i++)
                    if (i % every == 0 || i == sorted.length - 1)
                      Positioned(
                        left:
                            _labelsWidth +
                            (i * step - 16).clamp(0.0, math.max(width - 32, 0)),
                        child: Text(
                          hhmm(sorted[i].recordedAt),
                          style: labelStyle,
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

class _LinesPainter extends CustomPainter {
  _LinesPainter({
    required this.readings,
    required this.lo,
    required this.hi,
    required this.grid,
    required this.dotBorder,
  });

  final List<BloodPressureReading> readings;
  final double lo;
  final double hi;
  final Color grid;
  final Color dotBorder;

  /// Кривая через точки (Catmull-Rom в кубических Безье).
  Path _smooth(List<Offset> p) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    for (var i = 0; i < p.length - 1; i++) {
      final p0 = i > 0 ? p[i - 1] : p[i];
      final p1 = p[i];
      final p2 = p[i + 1];
      final p3 = i + 2 < p.length ? p[i + 2] : p2;
      path.cubicTo(
        p1.dx + (p2.dx - p0.dx) / 6,
        p1.dy + (p2.dy - p0.dy) / 6,
        p2.dx - (p3.dx - p1.dx) / 6,
        p2.dy - (p3.dy - p1.dy) / 6,
        p2.dx,
        p2.dy,
      );
    }
    return path;
  }

  void _dashed(Canvas canvas, Offset a, Offset b, double dash, Paint paint) {
    final total = (b - a).distance;
    final dir = (b - a) / total;
    for (var d = 0.0; d < total; d += dash * 2) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, total), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final range = (hi - lo) == 0 ? 1 : hi - lo;
    final step = w / (readings.length - 1);
    double y(int v) => h - (v - lo) / range * h;

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 1; i <= 6; i++) {
      final x = w * i / 7;
      _dashed(canvas, Offset(x, 0), Offset(x, h), 2, gridPaint);
    }
    for (var i = 0; i < 3; i++) {
      final yy = h * i / 2;
      _dashed(canvas, Offset(0, yy), Offset(w, yy), 4, gridPaint);
    }

    final sys = [
      for (var i = 0; i < readings.length; i++)
        Offset(i * step, y(readings[i].systolic)),
    ];
    final dia = [
      for (var i = 0; i < readings.length; i++)
        Offset(i * step, y(readings[i].diastolic)),
    ];

    final fill = _smooth(sys)
      ..lineTo(sys.last.dx, h)
      ..lineTo(sys.first.dx, h)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            systolicColor.withValues(alpha: 0.3),
            systolicColor.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );

    Paint line(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(_smooth(dia), line(diastolicColor));
    canvas.drawPath(_smooth(sys), line(systolicColor));

    for (final (points, color) in [
      (dia, diastolicColor),
      (sys, systolicColor),
    ]) {
      for (final p in points) {
        canvas.drawCircle(p, 4.5, Paint()..color = dotBorder);
        canvas.drawCircle(p, 3.5, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      old.readings != readings ||
      old.grid != grid ||
      old.dotBorder != dotBorder;
}
