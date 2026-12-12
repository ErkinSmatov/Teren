import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/convex/convex_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../auth/ui/sign_in_buttons.dart';
import '../../domain/onboarding_data.dart';

/// Экран расчёта плана: пока сервер считает цели.
class CreatingPlanStep extends StatelessWidget {
  const CreatingPlanStep({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (error != null) {
      return Column(
        spacing: 16,
        children: [
          Icon(LucideIcons.wifiOff, size: 40, color: c.mutedForeground),
          Text(error!, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: const Text('Повторить')),
        ],
      );
    }
    return Column(
      spacing: 24,
      children: [
        const SizedBox(height: 40),
        SizedBox.square(
          dimension: 96,
          child: CircularProgressIndicator(
            strokeWidth: 6,
            color: c.primary,
            backgroundColor: c.secondary.withValues(alpha: 0.3),
          ),
        ),
        Text(
          'Считаем калории и БЖУ\nпо вашим ответам…',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: c.mutedForeground),
        ),
      ],
    );
  }
}

/// Готовый план: калории и БЖУ на день.
class PlanStep extends StatelessWidget {
  const PlanStep({super.key, required this.targets});

  final NutritionTargets targets;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      spacing: 12,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28),
          decoration: BoxDecoration(
            color: c.base,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Text(
                targets.calories.round().toString(),
                style: AppTheme.numeric(size: 64),
              ),
              Text(
                'ккал в день',
                style: TextStyle(fontSize: 15, color: c.mutedForeground),
              ),
            ],
          ),
        ),
        Row(
          spacing: 12,
          children: [
            _Macro('Белки', targets.protein, c.protein),
            _Macro('Жиры', targets.fat, c.fat),
            _Macro('Углеводы', targets.carbs, c.carb),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Цели можно изменить в профиле в любой момент.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: c.mutedForeground),
        ),
      ],
    );
  }
}

class _Macro extends StatelessWidget {
  const _Macro(this.label, this.grams, this.color);

  final String label;
  final double grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: c.base,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          spacing: 6,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            Text('${grams.round()} г', style: AppTheme.numeric(size: 22)),
            Text(
              label,
              style: TextStyle(fontSize: 13, color: c.mutedForeground),
            ),
          ],
        ),
      ),
    );
  }
}

/// Имя: необязательно.
class NameStep extends StatelessWidget {
  const NameStep({super.key, required this.initial, required this.onChanged});

  final String initial;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TextFormField(
      initialValue: initial,
      onChanged: onChanged,
      autofocus: true,
      maxLength: 40,
      textCapitalization: TextCapitalization.words,
      style: const TextStyle(fontSize: 20),
      decoration: InputDecoration(
        hintText: 'Имя',
        filled: true,
        fillColor: c.base,
        counterText: '',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(20),
      ),
    );
  }
}

/// Сохранение: аккаунт или гость.
/// Последний шаг: вход через Apple, Google, телефон или без аккаунта.
/// Если человек уже вошёл (с приветствия), остаётся одна кнопка.
class AccountStep extends ConsumerWidget {
  const AccountStep({super.key, required this.isBusy, required this.onFinish});

  final bool isBusy;

  /// Сохранить ответы. Гостя сначала впустит анонимно.
  final Future<void> Function() onFinish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    if (ref.watch(isSignedInProvider)) {
      return PrimaryButton(
        label: 'Сохранить и начать',
        loading: isBusy,
        onPressed: onFinish,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SignInButtons(enabled: !isBusy, onSignedIn: onFinish),
        const SizedBox(height: 4),
        TextButton(
          onPressed: isBusy ? null : onFinish,
          child: isBusy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Продолжить без аккаунта'),
        ),
        Text(
          'Без аккаунта данные хранятся только на этом телефоне. '
          'Войти можно позже в профиле.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: c.mutedForeground),
        ),
      ],
    );
  }
}
