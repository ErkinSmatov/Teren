import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/convex/convex_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../home/data/home_providers.dart';
import '../../home/ui/widgets/calorie_card.dart';
import '../../home/ui/widgets/nutrient_tiles.dart';
import '../data/meal_api.dart';
import '../data/meal_providers.dart';
import '../domain/meal_details.dart';

/// Карточка блюда: итоги, нутриенты и ингредиенты.
/// Пока бэкенд считает блюдо, показываем заглушки.
class MealScreen extends ConsumerWidget {
  const MealScreen({super.key, required this.mealId});

  final String mealId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить блюдо?'),
        content: const Text('Оно пропадёт из рациона и итогов дня.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: context.colors.destructive,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(mealApiProvider).delete(mealId);
      if (context.mounted) context.go(Routes.home);
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'Не удалось удалить блюдо', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(mealDetailsProvider(mealId));
    final details = async.value;

    // Блюдо удалили (в том числе с другого устройства) — уходим на главную.
    if (async.hasValue && details == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(Routes.home);
      });
    }

    final loading = details == null || !details.isDone;
    final targets = ref.watch(targetsProvider);

    return AppScreen(
      title: 'Блюдо',
      actions: [
        if (details?.canFavorite == true) _FavoriteButton(mealId: mealId),
        IconButton(
          tooltip: 'Удалить',
          onPressed: () => _delete(context, ref),
          icon: Icon(LucideIcons.trash2, color: context.colors.red, size: 20),
        ),
      ],
      body: details?.isError == true
          ? const _ErrorState()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Title(name: loading ? null : details.meal.name ?? 'Блюдо'),
                if (loading)
                  const _Skeleton(height: 220)
                else
                  CalorieCard(
                    eaten: details.meal.macros,
                    targets: targets,
                    showActivity: false,
                  ),
                const SizedBox(height: 18),
                if (loading)
                  const _Skeleton(height: 260)
                else
                  NutrientTiles(
                    micros: details.meal.micros,
                    onOpenQuality: () =>
                        context.push(Routes.mealNutrients(mealId)),
                  ),
                const SizedBox(height: 32),
                _Items(
                  items: loading ? null : details.items,
                  onOpen: (item) => context.push(Routes.mealItem(item.id)),
                ),
                if (!loading && details.meal.hasPhoto)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: TextButton.icon(
                      onPressed: () => context.push(Routes.fixMeal(mealId)),
                      icon: const Icon(LucideIcons.wandSparkles, size: 18),
                      label: const Text('ИИ ошибся? Исправить блюдо'),
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.foreground,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
              ],
            ),
      footer: details?.isError == true
          ? _RetryButton(mealId: mealId)
          : PrimaryButton(
              label: 'Готово',
              onPressed: () => context.go(Routes.home),
            ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: name == null
          ? const Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.6,
                child: _Skeleton(height: 30),
              ),
            )
          : Text(
              name!,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                height: 1.15,
              ),
            ),
    );
  }
}

class _Items extends StatelessWidget {
  const _Items({required this.items, required this.onOpen});

  final List<MealItemRow>? items;
  final ValueChanged<MealItemRow> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: Text(
            'Ингредиенты',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
        if (items == null)
          for (var i = 0; i < 3; i++) const _Skeleton(height: 64)
        else
          for (final item in items!)
            Pressable(
              label: item.name,
              onTap: () => onOpen(item),
              child: SurfaceCard(
                radius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${item.grams.round()} г',
                            style: TextStyle(
                              fontSize: 13,
                              color: c.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${item.calories.round()} ккал',
                      style: AppTheme.numeric(size: 14),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 16,
                      color: c.mutedForeground,
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        spacing: 8,
        children: [
          Icon(LucideIcons.triangleAlert, size: 48, color: c.red),
          const SizedBox(height: 16),
          const Text(
            'Не удалось распознать блюдо',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          Text(
            'Что-то пошло не так при обработке. Попробуйте ещё раз.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
        ],
      ),
    );
  }
}

class _RetryButton extends ConsumerStatefulWidget {
  const _RetryButton({required this.mealId});

  final String mealId;

  @override
  ConsumerState<_RetryButton> createState() => _RetryButtonState();
}

class _RetryButtonState extends ConsumerState<_RetryButton> {
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    try {
      await ref.read(mealApiProvider).retry(widget.mealId);
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'Слишком много попыток. Попробуйте позже.',
          error: true,
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) =>
      PrimaryButton(label: 'Повторить', loading: _busy, onPressed: _retry);
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: context.colors.mutedForeground.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(24),
    ),
  );
}

/// Звёздочка «в избранное». Состояние берётся из подписки, поэтому
/// после нажатия звезда меняется, когда бэкенд подтвердит изменение.
class _FavoriteButton extends ConsumerStatefulWidget {
  const _FavoriteButton({required this.mealId});

  final String mealId;

  @override
  ConsumerState<_FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends ConsumerState<_FavoriteButton> {
  bool _pending = false;

  Future<void> _toggle(String? favoriteId) async {
    if (_pending) return;
    setState(() => _pending = true);
    final api = ref.read(mealApiProvider);
    try {
      if (favoriteId == null) {
        await api.addFavorite(widget.mealId);
      } else {
        await api.removeFavorite(favoriteId);
      }
      if (mounted) {
        showToast(
          context,
          favoriteId == null
              ? 'Добавлено в избранное'
              : 'Удалено из избранного',
        );
      }
    } on MealApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(
      convexQueryProvider(
        ConvexQuery('favorites/getMealFavorite:default', {
          'mealId': widget.mealId,
        }),
      ),
    );
    final favoriteId = async.value as String?;
    final isFavorite = favoriteId != null;
    final c = context.colors;
    return IconButton(
      tooltip: isFavorite ? 'Убрать из избранного' : 'В избранное',
      onPressed: async.hasValue && !_pending ? () => _toggle(favoriteId) : null,
      // В Lucide нет закрашенной звезды, поэтому для «в избранном»
      // берём закрашенную из Material.
      icon: isFavorite
          ? Icon(Icons.star_rounded, size: 24, color: c.amber)
          : Icon(LucideIcons.star, size: 20, color: c.foreground),
    );
  }
}
