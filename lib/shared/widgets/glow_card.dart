import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Карточка с цветным свечением: в тёмной теме — изнутри по краю,
/// в светлой — мягко снаружи.
class GlowCard extends StatelessWidget {
  const GlowCard({
    super.key,
    required this.darkGlow,
    required this.lightGlow,
    required this.child,
    this.radius = 24,
  });

  final Color darkGlow;
  final Color lightGlow;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (!dark) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: context.colors.base,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [BoxShadow(color: lightGlow, blurRadius: 20)],
        ),
        child: child,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CustomPaint(
        painter: _InsetGlowPainter(color: darkGlow, radius: radius),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// Внутреннее свечение по краю: размытая обводка, обрезанная формой карточки.
class _InsetGlowPainter extends CustomPainter {
  _InsetGlowPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF15181F));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 24
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  @override
  bool shouldRepaint(_InsetGlowPainter old) => old.color != color;
}
