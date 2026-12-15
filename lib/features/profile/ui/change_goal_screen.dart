import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../onboarding/domain/onboarding_data.dart';
import '../../onboarding/ui/steps/choice_step.dart';
import '../../onboarding/ui/steps/rate_step.dart';
import '../../onboarding/ui/steps/wheel_step.dart';
import '../data/profile_providers.dart';
import '../data/settings_api.dart';

/// Смена цели: снизить / сохранить / набрать вес, целевой вес и темп.
/// Показывает, как изменятся нормы, и сохраняет их вместе с целью.
class ChangeGoalScreen extends ConsumerStatefulWidget {
  const ChangeGoalScreen({super.key});

  @override
  ConsumerState<ChangeGoalScreen> createState() => _ChangeGoalScreenState();
}

enum _Step { goal, target, rate, preview }

class _ChangeGoalScreenState extends ConsumerState<ChangeGoalScreen> {
  var _step = _Step.goal;
  Goal? _goal;
  double? _target;
  double _rate = 0.5;
  Map<String, dynamic>? _newTargets;
  var _busy = false;

  Map? get _data => ref.read(profileProvider).value?['data'] as Map?;

  double get _weight => (_data?['weight'] as num?)?.toDouble() ?? 70;

  void _init(Map data) {
    if (_goal != null) return;
    _goal = Goal.values.where((g) => g.wire == data['goal']).firstOrNull;
    _target = (data['targetWeight'] as num?)?.toDouble();
    _rate = (data['weightChangeRate'] as num?)?.toDouble() ?? 0.5;
  }

  /// Целевой вес должен быть по нужную сторону от текущего.
  double _validTarget(Goal goal) {
    final t = _target;
    return switch (goal) {
      Goal.lose => t != null && t < _weight ? t : _weight - 5,
      Goal.gain => t != null && t > _weight ? t : _weight + 5,
      Goal.maintain => _weight,
    };
  }

  Future<void> _next() async {
    final goal = _goal;
    if (goal == null) return;
    switch (_step) {
      case _Step.goal:
        if (goal == Goal.maintain) {
          await _preview();
        } else {
          setState(() {
            _target = _validTarget(goal);
            _step = _Step.target;
          });
        }
      case _Step.target:
        setState(() => _step = _Step.rate);
      case _Step.rate:
        await _preview();
      case _Step.preview:
        await _save();
    }
  }

  void _back() {
    setState(() {
      _step = switch (_step) {
        _Step.preview when _goal == Goal.maintain => _Step.goal,
        _Step.preview => _Step.rate,
        _Step.rate => _Step.target,
        _ => _Step.goal,
      };
    });
  }

  Map<String, Object?> _changedData() => {
    ..._data!,
    'goal': _goal!.wire,
    'targetWeight': _goal == Goal.maintain ? _weight : _target,
    'weightChangeRate': _rate,
  };

  Future<void> _preview() async {
    setState(() => _busy = true);
    try {
      final t = await ref
          .read(settingsApiProvider)
          .computeTargets(targetsArgsFrom(_changedData()));
      if (!mounted) return;
      setState(() {
        _newTargets = t;
        _step = _Step.preview;
      });
    } catch (_) {
      if (mounted) showToast(context, 'Не удалось рассчитать', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await ref.read(settingsApiProvider).updateProfile({
        'data': _changedData(),
        'targets': _newTargets,
      });
      if (!mounted) return;
      showToast(context, 'Цель обновлена, нормы пересчитаны');
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(
        context,
        'Не удалось сохранить цель. Попробуйте ещё раз',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).value;
    final data = profile?['data'] as Map?;
    if (data != null) _init(data);
    final c = context.colors;

    final (title, body) = switch (_step) {
      _Step.goal => (
        'Какая у вас цель?',
        ChoiceStep<Goal>(
          options: [for (final g in Goal.values) ChoiceOption(g, g.label)],
          selected: _goal,
          onSelect: (g) => setState(() => _goal = g),
        ),
      ),
      _Step.target => (
        'Желаемый вес',
        WheelStep(
          key: ValueKey(_goal),
          min: 30,
          max: 250,
          step: 0.5,
          decimals: 1,
          value: _target ?? _weight,
          unit: 'кг',
          onChanged: (v) => setState(() => _target = v),
        ),
      ),
      _Step.rate => (
        'С какой скоростью?',
        RateStep(
          rate: _rate,
          weightKg: _weight,
          targetWeightKg: _target ?? _weight,
          onChanged: (v) => setState(() => _rate = v),
        ),
      ),
      _Step.preview => (
        'Новые нормы',
        _Preview(before: profile?['targets'] as Map?, after: _newTargets),
      ),
    };

    final wrongSide =
        _step == _Step.target &&
        ((_goal == Goal.lose && (_target ?? _weight) >= _weight) ||
            (_goal == Goal.gain && (_target ?? _weight) <= _weight));

    return PopScope(
      canPop: _step == _Step.goal,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AppScreen(
        title: 'Цель',
        onBack: _step == _Step.goal ? null : _back,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenTitle(title: title),
            if (data == null)
              const Center(child: CircularProgressIndicator())
            else
              body,
            if (wrongSide)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _goal == Goal.lose
                      ? 'Должен быть меньше текущего веса'
                      : 'Должен быть больше текущего веса',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.destructive),
                ),
              ),
          ],
        ),
        footer: PrimaryButton(
          label: _step == _Step.preview ? 'Сохранить' : 'Далее',
          loading: _busy,
          onPressed: data == null || _goal == null || wrongSide ? null : _next,
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.before, required this.after});

  final Map? before;
  final Map? after;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    String v(Map? m, String k) =>
        m == null ? '—' : ((m[k] as num?) ?? 0).round().toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (final (k, label, unit) in [
                ('calories', 'Калории', 'ккал'),
                ('protein', 'Белки', 'г'),
                ('fat', 'Жиры', 'г'),
                ('carbs', 'Углеводы', 'г'),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                      Text(
                        '${v(before, k)} → ',
                        style: TextStyle(
                          fontSize: 16,
                          color: c.mutedForeground,
                        ),
                      ),
                      Text(
                        '${v(after, k)} $unit',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Text(
          'Нормы БЖУ, настроенные вручную, будут заменены.',
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
      ],
    );
  }
}
