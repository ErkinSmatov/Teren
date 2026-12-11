import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/ring_progress.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../data/home_providers.dart';
import '../../domain/meal.dart';

const _weekLetters = ['П', 'В', 'С', 'Ч', 'П', 'С', 'В'];

/// Неделя пн–вс: буква дня, число и кольцо Б/Ж/У за день.
class DaySelector extends ConsumerWidget {
  const DaySelector({super.key, required this.weekTotals});

  /// Итоги БЖУ по каждому дню недели.
  final List<Macros> weekTotals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final week = ref.watch(weekBoundsProvider);
    final selected = ref.watch(selectedDayProvider);
    final targetKcal = ref.watch(targetsProvider).calories;
    final today = todayIndex();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 7; i++)
            _Day(
              letter: _weekLetters[i],
              number: week.day(i).day.toString().padLeft(2, '0'),
              isSelected: i == selected,
              isToday: i == today,
              segments: _segments(c, weekTotals.elementAtOrNull(i), targetKcal),
              onTap: () => ref.read(selectedDayProvider.notifier).select(i),
            ),
        ],
      ),
    );
  }

  static List<RingSegment> _segments(AppColors c, Macros? m, double target) {
    final t = m ?? Macros.zero;
    // Знаменатель — больше из цели и съеденного, чтобы кольцо не переполнялось.
    final total = math.max(target, t.kcalFromMacros);
    return [
      (value: ratio(t.carbs * 4, total), color: c.carb),
      (value: ratio(t.protein * 4, total), color: c.protein),
      (value: ratio(t.fat * 9, total), color: c.fat),
    ];
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.letter,
    required this.number,
    required this.isSelected,
    required this.isToday,
    required this.segments,
    required this.onTap,
  });

  final String letter;
  final String number;
  final bool isSelected;
  final bool isToday;
  final List<RingSegment> segments;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = isSelected ? c.primaryForeground : c.foreground;
    return Flexible(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 48),
        child: Pressable(
          onTap: onTap,
          label: 'День $number',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? c.primary
                  : isToday
                  ? c.primary.withValues(alpha: 0.15)
                  : const Color(0x00000000),
              borderRadius: BorderRadius.circular(24),
              boxShadow: isSelected
                  ? const [
                      BoxShadow(
                        color: Color(0x0D000000),
                        offset: Offset(0, 4),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              spacing: 6,
              children: [
                Text(
                  letter,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                RingProgress(
                  size: 34,
                  segments: segments,
                  trackColor: c.mutedForeground.withValues(alpha: 0.2),
                  child: Center(
                    child: Text(
                      number,
                      style: AppTheme.numeric(size: 12).copyWith(color: fg),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
