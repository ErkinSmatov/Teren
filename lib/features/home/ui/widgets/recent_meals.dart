import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/ring_progress.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../data/home_providers.dart';
import '../../domain/meal.dart';
import 'home_empty_state.dart';

/// «Рацион»: блюда выбранного дня горизонтальной лентой.
class RecentMeals extends ConsumerWidget {
  const RecentMeals({super.key, required this.meals, this.onAdd, this.onOpen});

  final List<Meal> meals;

  /// null — без кнопки добавления (история прошлых дней).
  final VoidCallback? onAdd;

  /// null — карточки не открываются (просмотр чужих данных).
  final ValueChanged<Meal>? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final targetKcal = ref.watch(targetsProvider).calories;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'Рацион',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
          if (meals.isEmpty)
            HomeEmptyState(
              text: onAdd == null
                  ? 'Пока нет блюд'
                  : 'Добавьте блюда, чтобы увидеть их здесь…',
              onTap: onAdd,
            )
          else
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: meals.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _MealCard(
                  meal: meals[i],
                  targetKcal: targetKcal,
                  onTap: onOpen == null ? null : () => onOpen!(meals[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.meal, required this.targetKcal, this.onTap});

  final Meal meal;
  final double targetKcal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = meal.macros;
    final time =
        '${meal.time.hour.toString().padLeft(2, '0')}:'
        '${meal.time.minute.toString().padLeft(2, '0')}';

    return Pressable(
      onTap: onTap,
      label: meal.name ?? 'Блюдо',
      child: SurfaceCard(
        width: 169,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: 8,
              children: [
                _Thumbnail(meal: meal, targetKcal: targetKcal),
                Text(
                  time,
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ],
            ),
            const SizedBox(height: 12),
            meal.isProcessing
                ? const _Skeleton(height: 14, width: double.infinity)
                : Text(
                    meal.name ?? 'Блюдо без названия',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
            const Spacer(),
            Row(
              spacing: 12,
              children: [
                _MacroValue(
                  LucideIcons.beef,
                  c.protein,
                  m.protein,
                  meal.isProcessing,
                ),
                _MacroValue(
                  LucideIcons.wheat,
                  c.carb,
                  m.carbs,
                  meal.isProcessing,
                ),
                _MacroValue(
                  LucideIcons.droplet,
                  c.fat,
                  m.fat,
                  meal.isProcessing,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.meal, required this.targetKcal});

  final Meal meal;
  final double targetKcal;

  static const _photo = 60.0;
  static const _ring = 68.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = meal.macros;
    return RingProgress(
      size: _ring,
      // Доля дневной цели, которую закрывает это блюдо.
      segments: [
        (value: ratio(m.carbs * 4, targetKcal), color: c.carb),
        (value: ratio(m.protein * 4, targetKcal), color: c.protein),
        (value: ratio(m.fat * 9, targetKcal), color: c.fat),
      ],
      trackColor: c.mutedForeground.withValues(alpha: 0.2),
      child: Center(
        child: ClipOval(
          child: Container(
            width: _photo,
            height: _photo,
            color: c.base,
            child: meal.photoUrl == null
                ? Icon(
                    LucideIcons.utensilsCrossed,
                    size: 24,
                    color: c.mutedForeground.withValues(alpha: 0.6),
                  )
                : Image.network(
                    meal.photoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      LucideIcons.utensilsCrossed,
                      size: 24,
                      color: c.mutedForeground.withValues(alpha: 0.6),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _MacroValue extends StatelessWidget {
  const _MacroValue(this.icon, this.color, this.value, this.loading);

  final IconData icon;
  final Color color;
  final double value;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 14, color: color),
        loading
            ? const _Skeleton(height: 12, width: 16)
            : Text('${value.round()}', style: AppTheme.numeric(size: 12)),
      ],
    );
  }
}

/// Пульсирующая заглушка, пока идёт анализ блюда.
class _Skeleton extends StatefulWidget {
  const _Skeleton({required this.height, required this.width});

  final double height;
  final double width;

  @override
  State<_Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<_Skeleton>
    with SingleTickerProviderStateMixin {
  late final _ctl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FadeTransition(
      opacity: Tween(begin: 0.4, end: 1.0).animate(_ctl),
      child: Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: c.mutedForeground.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}
