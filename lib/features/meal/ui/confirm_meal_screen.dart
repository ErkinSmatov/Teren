import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../add/data/photo_processing.dart';
import '../data/meal_api.dart';
import '../domain/backfill.dart';
import '../domain/meal_draft.dart';
import 'widgets/backfill_time_card.dart';
import 'widgets/grams_stepper.dart';

/// Откуда пришло блюдо на проверку.
sealed class ConfirmMealSource {
  const ConfirmMealSource();
  const factory ConfirmMealSource.description(String text) = _FromText;

  /// Снимок с камеры или из галереи. [aspect] — пропорции видимой области
  /// камеры: по ним кадр обрезается так, как его видел человек.
  const factory ConfirmMealSource.photo(String path, {double? aspect}) =
      _FromPhoto;

  /// Блюдо из избранного: ИИ не нужен, ингредиенты уже известны.
  const factory ConfirmMealSource.favorite(String favoriteId) = _FromFavorite;
}

class _FromFavorite extends ConfirmMealSource {
  const _FromFavorite(this.favoriteId);
  final String favoriteId;
}

class _FromPhoto extends ConfirmMealSource {
  const _FromPhoto(this.path, {this.aspect});
  final String path;
  final double? aspect;
}

class _FromText extends ConfirmMealSource {
  const _FromText(this.text);
  final String text;
}

/// «Проверьте блюдо»: ИИ предлагает ингредиенты и граммы,
/// человек правит их и подтверждает.
class ConfirmMealScreen extends ConsumerStatefulWidget {
  const ConfirmMealScreen({super.key, required this.source});

  final ConfirmMealSource source;

  @override
  ConsumerState<ConfirmMealScreen> createState() => _ConfirmMealScreenState();
}

class _ConfirmMealScreenState extends ConsumerState<ConfirmMealScreen> {
  List<DraftItem> _items = [];
  String _mealName = '';
  bool _detecting = true;
  bool _confirming = false;
  bool _done = false;
  String? _photoStorageId;

  /// Прошлый день, если блюдо добавляют задним числом (выбран на главной).
  late final DateTime? _pastDay = ref.read(addMealPastDayProvider);
  MealSlot _slot = MealSlot.dinner;
  TimeOfDay _time = TimeOfDay(hour: MealSlot.dinner.hour, minute: 0);

  /// Фото избранного блюда приходит ссылкой с бэкенда.
  String? _photoUrl;

  String? get _description => switch (widget.source) {
    _FromText(:final text) => text,
    _FromPhoto() || _FromFavorite() => null,
  };

  String? get _photoPath => switch (widget.source) {
    _FromPhoto(:final path) => path,
    _FromText() || _FromFavorite() => null,
  };

  @override
  void initState() {
    super.initState();
    _detect();
  }

  Future<void> _detect() async {
    final api = ref.read(mealApiProvider);
    try {
      if (widget.source case _FromFavorite(:final favoriteId)) {
        final favorite = await api.getFavorite(favoriteId);
        if (favorite == null) {
          return _leaveWithError('Блюдо не найдено в избранном');
        }
        if (!mounted) return;
        setState(() {
          _mealName = favorite.name;
          _items = favorite.toDraft();
          _photoStorageId = favorite.photoStorageId;
          _photoUrl = favorite.photoUrl;
          _detecting = false;
        });
        return;
      }
      final detected = switch (widget.source) {
        _FromText(:final text) => await api.detectFromText(text),
        _FromPhoto(:final path, :final aspect) => await api.detectFromPhoto(
          _photoStorageId = await api.uploadPhoto(
            await prepareMealPhoto(
              await File(path).readAsBytes(),
              aspect: aspect,
            ),
          ),
        ),
        _FromFavorite() => throw StateError('обработано выше'),
      };
      if (!mounted) return;
      setState(() {
        _mealName = detected.name;
        _items = detected.items;
        _detecting = false;
      });
    } on MealApiException catch (e) {
      _leaveWithError(e.message);
    } catch (_) {
      _leaveWithError('Ошибка при анализе блюда');
    }
  }

  void _leaveWithError(String message) {
    if (!mounted) return;
    showToast(context, message, error: true);
    _done = true;
    context.go(Routes.home);
  }

  Future<void> _confirm() async {
    setState(() => _confirming = true);
    try {
      await ref
          .read(mealApiProvider)
          .confirm(
            mealName: _mealName,
            items: _items,
            description: _description,
            photoStorageId: _photoStorageId,
            eatenAt: switch (_pastDay) {
              final day? => buildEatenAt(day, _time.hour, _time.minute),
              null => null,
            },
          );
      if (!mounted) return;
      setState(() => _done = true);
      context.go(Routes.home);
    } catch (_) {
      if (!mounted) return;
      setState(() => _confirming = false);
      showToast(context, 'Не удалось сохранить блюдо', error: true);
    }
  }

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Уйти без подтверждения?'),
        content: const Text('Список ингредиентов не будет сохранён.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Остаться'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: context.colors.destructive,
            ),
            child: const Text('Уйти'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  Future<void> _back() async {
    if (_done || await _confirmLeave()) {
      _done = true;
      if (mounted) context.pop();
    }
  }

  void _update(String id, DraftItem Function(DraftItem) change) => setState(
    () => _items = [for (final i in _items) i.id == id ? change(i) : i],
  );

  @override
  Widget build(BuildContext context) {
    final validCount = _items.where((i) => i.isValid).length;
    return PopScope(
      canPop: _done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AppScreen(
        title: 'Проверьте блюдо',
        onBack: _back,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_photoPath != null || _photoUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: _photoPath != null
                      ? Image.file(File(_photoPath!), fit: BoxFit.cover)
                      : Image.network(
                          _photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              ColoredBox(color: context.colors.muted),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (_pastDay case final day?) ...[
              BackfillTimeCard(
                day: day,
                slot: _slot,
                time: _time,
                onSlot: (slot) => setState(() {
                  _slot = slot;
                  _time = TimeOfDay(hour: slot.hour, minute: 0);
                }),
                onTime: (time) => setState(() => _time = time),
              ),
              const SizedBox(height: 20),
            ],
            _Ingredients(
              loading: _detecting,
              items: _items,
              onRename: (id, name) =>
                  _update(id, (i) => i.copyWith(name: name, clearSearch: true)),
              onGrams: (id, grams) =>
                  _update(id, (i) => i.copyWith(grams: grams)),
              onRemove: (id) =>
                  setState(() => _items.removeWhere((i) => i.id == id)),
              onAdd: () => setState(
                () => _items = [..._items, DraftItem(name: '', grams: 100)],
              ),
            ),
          ],
        ),
        footer: PrimaryButton(
          label: 'Подтвердить',
          loading: _confirming,
          onPressed: _detecting || validCount == 0 ? null : _confirm,
        ),
      ),
    );
  }
}

class _Ingredients extends StatelessWidget {
  const _Ingredients({
    required this.loading,
    required this.items,
    required this.onRename,
    required this.onGrams,
    required this.onRemove,
    required this.onAdd,
  });

  final bool loading;
  final List<DraftItem> items;
  final void Function(String id, String name) onRename;
  final void Function(String id, int grams) onGrams;
  final ValueChanged<String> onRemove;
  final VoidCallback onAdd;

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
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        if (loading) ...[
          for (final w in const [0.75, 0.65, 0.6]) _SkeletonRow(widthFactor: w),
        ] else ...[
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  const Text(
                    'Список пуст',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Добавьте хотя бы один ингредиент, чтобы продолжить',
                    style: TextStyle(fontSize: 14, color: c.mutedForeground),
                  ),
                ],
              ),
            ),
          for (final item in items)
            _IngredientRow(
              key: ValueKey(item.id),
              item: item,
              onRename: (name) => onRename(item.id, name),
              onGrams: (grams) => onGrams(item.id, grams),
              onRemove: () => onRemove(item.id),
            ),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: Icon(LucideIcons.plus, size: 14, color: c.mutedForeground),
            label: Text(
              'Добавить ингредиент',
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              side: BorderSide(color: c.mutedForeground.withValues(alpha: 0.3)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({
    super.key,
    required this.item,
    required this.onRename,
    required this.onGrams,
    required this.onRemove,
  });

  final DraftItem item;
  final ValueChanged<String> onRename;
  final ValueChanged<int> onGrams;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: item.name,
                  onChanged: onRename,
                  maxLength: 100,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'Название',
                    hintStyle: TextStyle(color: c.mutedForeground),
                    border: InputBorder.none,
                    counterText: '',
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Удалить ингредиент',
                onPressed: onRemove,
                icon: Icon(LucideIcons.trash2, size: 18, color: c.red),
              ),
            ],
          ),
          GramsStepper(value: item.grams, onChanged: onGrams),
        ],
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.widthFactor});

  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget bar(double h, {double? w, double? factor}) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: factor,
      child: Container(
        height: h,
        width: w,
        decoration: BoxDecoration(
          color: c.mutedForeground.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          bar(14, factor: widthFactor),
          bar(44, w: 116),
        ],
      ),
    );
  }
}
