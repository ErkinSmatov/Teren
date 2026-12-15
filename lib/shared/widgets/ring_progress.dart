import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Отрезок кольца: доля окружности и цвет.
typedef RingSegment = ({double value, Color color});

/// Кольцевой прогресс. Два режима:
/// - [segments] — несколько цветных отрезков подряд (Б/Ж/У);
/// - [gradient] — один отрезок с градиентом и «ручкой» на конце.
///
/// Значения анимируются от нуля при первом показе и плавно при изменении.
class RingProgress extends StatelessWidget {
  const RingProgress({
    super.key,
    this.segments = const [],
    this.gradient,
    this.value = 0,
    this.endCapColor,
    required this.trackColor,
    this.strokeWidth = 3,
    this.size,
    this.child,
  });

  final List<RingSegment> segments;
  final List<Color>? gradient;
  final double value;
  final Color? endCapColor;
  final Color trackColor;
  final double strokeWidth;
  final double? size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final target = gradient != null
        ? [value]
        : [for (final s in segments) s.value];
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (context, appear, _) => _AnimatedValues(
        values: target,
        builder: (values) => CustomPaint(
          size: size == null ? Size.infinite : Size.square(size!),
          painter: _RingPainter(
            values: [for (final v in values) v * appear],
            colors: [for (final s in segments) s.color],
            gradient: gradient,
            endCapColor: endCapColor,
            trackColor: trackColor,
            strokeWidth: strokeWidth,
          ),
          child: size == null
              ? child
              : SizedBox.square(dimension: size, child: child),
        ),
      ),
    );
  }
}

/// Плавно переводит список чисел к новым значениям.
class _AnimatedValues extends StatelessWidget {
  const _AnimatedValues({required this.values, required this.builder});

  final List<double> values;
  final Widget Function(List<double>) builder;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return builder(const []);
    return TweenAnimationBuilder<List<double>>(
      tween: _ListTween(end: values),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => builder(v),
    );
  }
}

class _ListTween extends Tween<List<double>> {
  _ListTween({required super.end});

  @override
  List<double> lerp(double t) {
    final b = begin ?? List.filled(end!.length, 0.0);
    return [
      for (var i = 0; i < end!.length; i++)
        (i < b.length ? b[i] : 0) + (end![i] - (i < b.length ? b[i] : 0)) * t,
    ];
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.values,
    required this.colors,
    required this.gradient,
    required this.endCapColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final List<double> values;
  final List<Color> colors;
  final List<Color>? gradient;
  final Color? endCapColor;
  final Color trackColor;
  final double strokeWidth;

  static const _start = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final center = size.center(Offset.zero);
    final radius = (side - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, stroke..color = trackColor);

    if (gradient != null) {
      final v = values.first.clamp(0.0, 1.0);
      if (v <= 0) return;
      final sweep = v * 2 * math.pi;
      // Линейный градиент по диагонали снизу-слева вверх-вправо:
      // насыщенный цвет внизу кольца, светлый — сверху справа.
      // Прозрачность цвета дорожки иначе перешла бы на градиент.
      stroke
        ..color = const Color(0xFF000000)
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: gradient!,
        ).createShader(rect);
      canvas.drawArc(rect, _start, sweep, false, stroke);
      if (endCapColor != null) {
        final a = _start + sweep;
        final p = center + Offset(math.cos(a), math.sin(a)) * radius;
        canvas.drawCircle(
          p,
          strokeWidth,
          Paint()..color = const Color(0xFFFFFFFF),
        );
        canvas.drawCircle(p, strokeWidth - 2, Paint()..color = endCapColor!);
      }
      return;
    }

    var from = _start;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i].clamp(0.0, 1.0) * 2 * math.pi;
      if (sweep <= 0.001) continue;
      canvas.drawArc(rect, from, sweep, false, stroke..color = colors[i]);
      from += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.values != values ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}
