import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../home/domain/meal.dart';
import '../data/meal_api.dart';
import '../data/meal_providers.dart';
import '../domain/meal_item.dart';
import 'widgets/grams_stepper.dart';

/// Ингредиент блюда: состав на выбранную порцию и правка граммов.
class MealItemScreen extends ConsumerStatefulWidget {
  const MealItemScreen({super.key, required this.mealItemId});

  final String mealItemId;

  @override
  ConsumerState<MealItemScreen> createState() => _MealItemScreenState();
}

class _MealItemScreenState extends ConsumerState<MealItemScreen> {
  /// Граммы, которые человек выставил, но ещё не сохранил.
  int? _grams;
  bool _saving = false;

  Future<void> _save(MealItemDetails item) async {
    final grams = _grams;
    if (grams == null || grams == item.grams.round()) {
      context.pop();
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(mealApiProvider).updateItemGrams(item.id, grams);
      if (mounted) context.pop();
    } on MealApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } catch (_) {
      if (mounted) showToast(context, 'Не удалось сохранить', error: true);
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(mealItemProvider(widget.mealItemId));
    final item = async.value;

    // Ингредиент пропал: блюдо удалили или пересчитали.
    if (async.hasValue && item == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && context.canPop()) context.pop();
      });
    }

    if (item == null) {
      return const AppScreen(
        title: 'Ингредиент',
        body: Padding(
          padding: EdgeInsets.symmetric(vertical: 64),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final grams = _grams ?? item.grams.round();
    final macros = item.macrosFor(grams.toDouble());
    final changed = grams != item.grams.round();

    return AppScreen(
      title: 'Ингредиент',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenTitle(title: item.name),
          SurfaceCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Порция',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                GramsStepper(
                  value: grams,
                  onChanged: (g) => setState(() => _grams = g),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _MacrosCard(macros: macros),
          const SizedBox(height: 14),
          _ScoreCard(score: item.healthScore),
          const SizedBox(height: 14),
          Pressable(
            label: 'Все нутриенты',
            onTap: () => context.push(Routes.mealItemNutrients(item.id)),
            child: SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Витамины, минералы и другое',
                      style: TextStyle(fontSize: 15),
                    ),
                  ),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: context.colors.mutedForeground,
                  ),
                ],
              ),
            ),
          ),
          if (changed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Состав пересчитан на $grams г. Сохраните, чтобы обновить блюдо.',
                style: TextStyle(
                  fontSize: 13,
                  color: context.colors.mutedForeground,
                ),
              ),
            ),
        ],
      ),
      footer: PrimaryButton(
        label: changed ? 'Сохранить' : 'Готово',
        loading: _saving,
        onPressed: () => _save(item),
      ),
    );
  }
}

class _MacrosCard extends StatelessWidget {
  const _MacrosCard({required this.macros});

  final Macros macros;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget cell(String label, double grams, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Row(
            spacing: 6,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              ),
            ],
          ),
          Text('${grams.round()} г', style: AppTheme.numeric(size: 20)),
        ],
      ),
    );

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 6,
            children: [
              Text(
                '${macros.calories.round()}',
                style: AppTheme.numeric(size: 40),
              ),
              Text(
                'ккал',
                style: TextStyle(fontSize: 16, color: c.mutedForeground),
              ),
            ],
          ),
          Row(
            children: [
              cell('Белки', macros.protein, c.protein),
              cell('Жиры', macros.fat, c.fat),
              cell('Углеводы', macros.carbs, c.carb),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.score});

  final double score;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Полезность продукта',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${score.round()} из 100',
                style: AppTheme.numeric(size: 15, weight: FontWeight.w500),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (score / 100).clamp(0.0, 1.0),
              minHeight: 8,
              color: c.health,
              backgroundColor: c.muted,
            ),
          ),
        ],
      ),
    );
  }
}
