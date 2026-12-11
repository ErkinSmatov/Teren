import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/convex/convex_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../meal/data/meal_api.dart';
import '../../meal/domain/favorite.dart';
import '../../meal/ui/confirm_meal_screen.dart';

/// Подписка на список избранного: обновляется сама после добавления
/// или удаления, в том числе с другого устройства.
final favoritesProvider = Provider.autoDispose<AsyncValue<List<Favorite>>>((
  ref,
) {
  return ref
      .watch(
        convexQueryProvider(ConvexQuery('favorites/listFavorites:default')),
      )
      .whenData(
        (v) => [
          for (final f in (v as List? ?? const []))
            Favorite.fromJson(Map<String, dynamic>.from(f as Map)),
        ],
      );
});

/// «Избранное»: сохранённые блюда, которые можно записать снова.
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    Favorite favorite,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить из избранного?'),
        content: const Text(
          'Блюдо пропадёт из этого списка. Записи в рационе останутся.',
        ),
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
      await ref.read(mealApiProvider).removeFavorite(favorite.id);
    } on MealApiException catch (e) {
      if (context.mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    return AppScreen(
      title: 'Избранное',
      body: favorites.when(
        loading: () => const Padding(
          padding: EdgeInsets.only(top: 80),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => const _Message(
          title: 'Не удалось загрузить избранное',
          text: 'Проверьте интернет и попробуйте ещё раз.',
        ),
        data: (list) => list.isEmpty
            ? const _Message(
                title: 'Здесь пока пусто',
                text:
                    'Откройте записанное блюдо и нажмите на звёздочку — '
                    'оно появится здесь, и его можно будет добавить в пару '
                    'касаний.',
              )
            : Column(
                spacing: 8,
                children: [
                  for (final f in list)
                    _FavoriteCard(
                      favorite: f,
                      onTap: () => context.pushReplacement(
                        Routes.confirmMeal,
                        extra: ConfirmMealSource.favorite(f.id),
                      ),
                      onRemove: () => _remove(context, ref, f),
                    ),
                ],
              ),
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    required this.favorite,
    required this.onTap,
    required this.onRemove,
  });

  final Favorite favorite;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SurfaceCard(
        padding: const EdgeInsets.all(12),
        radius: 20,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox.square(
                dimension: 64,
                child: favorite.photoUrl == null
                    ? ColoredBox(
                        color: c.muted,
                        child: Icon(
                          LucideIcons.utensils,
                          color: c.mutedForeground,
                        ),
                      )
                    : Image.network(
                        favorite.photoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ColoredBox(color: c.muted),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    favorite.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    favorite.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.mutedForeground),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Удалить из избранного',
              onPressed: onRemove,
              icon: Icon(LucideIcons.trash2, size: 18, color: c.red),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 80, 16, 0),
      child: Column(
        spacing: 8,
        children: [
          Icon(LucideIcons.star, size: 40, color: c.mutedForeground),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
        ],
      ),
    );
  }
}
