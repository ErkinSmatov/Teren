import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../domain/meal.dart';

// Верхние границы дневной нормы.
const _fiberTarget = 40;
const _sugarTarget = 50;
const _sodiumTargetMg = 2300;

/// «Качество» крупно и три плитки: клетчатка, сахар, натрий.
class NutrientTiles extends StatelessWidget {
  const NutrientTiles({super.key, required this.micros, this.onOpenQuality});

  final Micros micros;
  final VoidCallback? onOpenQuality;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      children: [
        Pressable(
          onTap: onOpenQuality,
          label: 'Качество питания',
          child: _GlowTile(
            name: 'Качество',
            value: micros.score,
            target: 100,
            large: true,
            darkGlow: AppColors.dark.health,
            lightGlow: AppColors.light.health.withValues(alpha: 0.22),
          ),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: _GlowTile(
                name: 'Клетчатка',
                value: micros.fiber,
                target: _fiberTarget,
                darkGlow: const Color(0xFF56635E),
                lightGlow: const Color(0x4756635E),
              ),
            ),
            Expanded(
              child: _GlowTile(
                name: 'Сахар',
                value: micros.sugar,
                target: _sugarTarget,
                darkGlow: const Color(0xFFC1A4BD),
                lightGlow: const Color(0x4DC1A4BD),
              ),
            ),
            Expanded(
              child: _GlowTile(
                name: 'Натрий',
                // Бэкенд хранит натрий в граммах, норма — в мг.
                value: micros.sodium * 1000,
                target: _sodiumTargetMg,
                darkGlow: const Color(0xFF4772EB),
                lightGlow: const Color(0x384772EB),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Плитка «значение / цель» с цветным свечением:
/// в тёмной теме — изнутри по краю, в светлой — мягко снаружи.
class _GlowTile extends StatelessWidget {
  const _GlowTile({
    required this.name,
    required this.value,
    required this.target,
    required this.darkGlow,
    required this.lightGlow,
    this.large = false,
  });

  final String name;
  final double value;
  final num target;
  final Color darkGlow;
  final Color lightGlow;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(24);

    final content = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${value.round()}',
                  style: AppTheme.numeric(size: large ? 48 : 20),
                ),
                TextSpan(
                  text: '/$target',
                  style: AppTheme.numeric(
                    size: large ? 20 : 12,
                    weight: FontWeight.w400,
                  ).copyWith(color: c.foreground.withValues(alpha: 0.45)),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!dark) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: c.base,
          borderRadius: radius,
          boxShadow: [BoxShadow(color: lightGlow, blurRadius: 20)],
        ),
        child: content,
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: CustomPaint(
        painter: _InsetGlowPainter(color: darkGlow, radius: 24),
        child: SizedBox(width: double.infinity, child: content),
      ),
    );
  }
}

/// Внутреннее свечение по краю: размытая обводка, обрезанная формой плитки.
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
