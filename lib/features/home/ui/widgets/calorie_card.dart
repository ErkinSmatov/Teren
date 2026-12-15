import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/ring_progress.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../../onboarding/domain/onboarding_data.dart';
import '../../domain/meal.dart';

/// Цель по шагам, пока в профиле нет своей.
const _stepsGoal = 10000;

// Фирменные цвета карточки калорий: одинаковые в обеих темах.
const _ringGradient = [Color(0xFFEE6A22), Color(0xFFFEE8D9)];
const _ringCap = Color(0xFFF19062);
const _proteinGradient = [Color(0xFFF1853C), Color(0xFFF7F1E3)];
const _fatGradient = [Color(0xFF8489DA), Color(0xFFF7F1E3)];
const _carbGradient = [Color(0xFFF47F6E), Color(0xFFF7F1E3)];

/// Заливка полосы шагов.
const stepsGradient = [Color(0xFFC9F14C), Color(0xFFF7F1E3)];

/// Карточка «Калории»: кольцо остатка, полосы Б/Ж/У, итоги и шаги.
class CalorieCard extends StatelessWidget {
  const CalorieCard({
    super.key,
    required this.eaten,
    required this.targets,
    this.steps = 0,
    this.distanceMeters = 0,
    this.showActivity = true,
  });

  final Macros eaten;
  final NutritionTargets targets;
  final int steps;
  final double distanceMeters;

  /// Шаги имеют смысл для дня, а не для одного блюда.
  final bool showActivity;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final track = c.foreground.withValues(alpha: 0.12);
    final remaining = (targets.calories - eaten.calories).round();

    final macros = [
      ('Белки', eaten.protein, targets.protein, _proteinGradient),
      ('Жиры', eaten.fat, targets.fat, _fatGradient),
      ('Углеводы', eaten.carbs, targets.carbs, _carbGradient),
    ];

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: const Alignment(1, 0.8),
        stops: const [0.034, 0.526],
        colors: dark
            ? const [Color(0xFFC05B17), Color(0xFF1B1B1B)]
            : [const Color(0x38F97316), c.base],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 20,
        children: [
          const Text(
            'Калории',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Row(
            spacing: 16,
            children: [
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: RingProgress(
                    gradient: _ringGradient,
                    value: ratio(eaten.calories, targets.calories),
                    endCapColor: _ringCap,
                    trackColor: track,
                    strokeWidth: 8,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$remaining',
                            style: AppTheme.numeric(
                              size: 40,
                              weight: FontWeight.w400,
                            ),
                          ),
                          Text(
                            'Осталось',
                            style: TextStyle(
                              fontSize: 12,
                              color: c.foreground.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  spacing: 16,
                  children: [
                    for (final (name, value, target, gradient) in macros)
                      Column(
                        spacing: 6,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.foreground.withValues(alpha: 0.65),
                                  ),
                                ),
                              ),
                              _ValueOfTarget(value: value, target: target),
                            ],
                          ),
                          GradientBar(
                            value: ratio(value, target),
                            gradient: gradient,
                            track: track,
                            trackHeight: 9,
                            fillHeight: 5,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Total(label: 'Всего', value: targets.calories),
              if (showActivity)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      spacing: 6,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _thousands(steps),
                              style: AppTheme.numeric(size: 12),
                            ),
                            Icon(
                              LucideIcons.footprints,
                              size: 20,
                              color: c.foreground.withValues(alpha: 0.65),
                            ),
                            Text(
                              '${(distanceMeters / 1000).toStringAsFixed(1).replaceAll('.', ',')} км',
                              style:
                                  AppTheme.numeric(
                                    size: 12,
                                    weight: FontWeight.w400,
                                  ).copyWith(
                                    color: c.foreground.withValues(alpha: 0.45),
                                  ),
                            ),
                          ],
                        ),
                        GradientBar(
                          value: ratio(steps.toDouble(), _stepsGoal.toDouble()),
                          gradient: stepsGradient,
                          track: track,
                          trackHeight: 6,
                          fillHeight: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              if (!showActivity) const Spacer(),
              _Total(label: 'Съедено', value: eaten.calories, alignEnd: true),
            ],
          ),
        ],
      ),
    );
  }

  /// 12345 → «12 345».
  static String _thousands(int v) => v.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ' ',
  );
}

class _ValueOfTarget extends StatelessWidget {
  const _ValueOfTarget({required this.value, required this.target});

  final double value;
  final double target;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${value.round()}', style: AppTheme.numeric(size: 20)),
          TextSpan(
            text: '/${target.round()}',
            style: AppTheme.numeric(
              size: 12,
              weight: FontWeight.w400,
            ).copyWith(color: c.foreground.withValues(alpha: 0.45)),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final double value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: c.foreground.withValues(alpha: 0.65),
          ),
        ),
        Text('${value.round()}', style: AppTheme.numeric(size: 20)),
      ],
    );
  }
}

/// Полоса прогресса с градиентной заливкой поверх дорожки.
class GradientBar extends StatelessWidget {
  const GradientBar({
    super.key,
    required this.value,
    required this.gradient,
    required this.track,
    required this.trackHeight,
    required this.fillHeight,
  });

  final double value;
  final List<Color> gradient;
  final Color track;
  final double trackHeight;
  final double fillHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: trackHeight,
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(trackHeight / 2),
      ),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 750),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => FractionallySizedBox(
          widthFactor: v,
          child: Container(
            height: fillHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: gradient),
              borderRadius: BorderRadius.circular(fillHeight / 2),
            ),
          ),
        ),
      ),
    );
  }
}
