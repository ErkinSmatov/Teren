import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/ring_progress.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../onboarding/domain/onboarding_data.dart';
import '../data/profile_providers.dart';
import '../data/settings_api.dart';

/// Ручная настройка целей: калории и граммы белков, углеводов, жиров.
class MacroTargetsScreen extends ConsumerStatefulWidget {
  const MacroTargetsScreen({super.key});

  @override
  ConsumerState<MacroTargetsScreen> createState() => _MacroTargetsScreenState();
}

enum _Field { calories, protein, carbs, fat }

class _MacroTargetsScreenState extends ConsumerState<MacroTargetsScreen> {
  final _ctl = {for (final f in _Field.values) f: TextEditingController()};
  var _filled = false;
  var _saving = false;
  var _computing = false;

  @override
  void dispose() {
    for (final c in _ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  int _v(_Field f) => int.tryParse(_ctl[f]!.text) ?? 0;

  void _fill(Map t) {
    for (final f in _Field.values) {
      _ctl[f]!.text = ((t[f.name] as num?) ?? 0).round().toString();
    }
  }

  Future<void> _auto(Map data) async {
    setState(() => _computing = true);
    try {
      final t = await ref
          .read(settingsApiProvider)
          .computeTargets(targetsArgsFrom(data));
      if (mounted) setState(() => _fill(t));
    } catch (_) {
      if (mounted) showToast(context, 'Не удалось рассчитать', error: true);
    } finally {
      if (mounted) setState(() => _computing = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(settingsApiProvider).updateProfile({
        'targets': {for (final f in _Field.values) f.name: _v(f).toDouble()},
      });
      if (mounted) context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, 'Не удалось сохранить цели', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final profile = ref.watch(profileProvider).value;
    final targets = profile?['targets'] as Map?;
    final data = profile?['data'] as Map?;
    if (!_filled && targets != null) {
      _filled = true;
      _fill(targets);
    }
    final macroKcal =
        _v(_Field.protein) * 4 + _v(_Field.carbs) * 4 + _v(_Field.fat) * 9;
    double share(int kcal) => macroKcal == 0 ? 0 : kcal / macroKcal;

    final tiles = [
      (
        _Field.calories,
        'Калории',
        'ккал',
        c.orange,
        macroKcal == 0
            ? 0.0
            : (_v(_Field.calories) / macroKcal).clamp(0.0, 1.0),
      ),
      (_Field.protein, 'Белки', 'г', c.red, share(_v(_Field.protein) * 4)),
      (_Field.carbs, 'Углеводы', 'г', c.amber, share(_v(_Field.carbs) * 4)),
      (_Field.fat, 'Жиры', 'г', c.green, share(_v(_Field.fat) * 9)),
    ];

    return AppScreen(
      title: 'Цели по БЖУ',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (data != null)
            Pressable(
              label: 'Изменить цель',
              onTap: () => context.push(Routes.changeGoal),
              child: SurfaceCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  spacing: 12,
                  children: [
                    Icon(LucideIcons.target, size: 22, color: c.foreground),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Моя цель',
                            style: TextStyle(
                              fontSize: 12,
                              color: c.mutedForeground,
                            ),
                          ),
                          Text(
                            goalSummary(data),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 20,
                      color: c.mutedForeground,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              for (final (field, label, unit, color, ratio) in tiles)
                SurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: RingProgress(
                    value: ratio,
                    gradient: [color, color.withValues(alpha: 0.6)],
                    trackColor: c.foreground.withValues(alpha: 0.1),
                    strokeWidth: 8,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 96,
                            child: TextField(
                              controller: _ctl[field],
                              textAlign: TextAlign.center,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(5),
                              ],
                              style: AppTheme.numeric(size: 26),
                              decoration: const InputDecoration(
                                isCollapsed: true,
                                border: InputBorder.none,
                                filled: false,
                                hintText: '0',
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          Text(
                            '$label, $unit',
                            style: TextStyle(
                              fontSize: 12,
                              color: c.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Из БЖУ получается $macroKcal ккал.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: c.mutedForeground),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: data == null || _computing ? null : () => _auto(data),
            style: OutlinedButton.styleFrom(
              foregroundColor: c.foreground,
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text(_computing ? 'Считаем…' : 'Рассчитать автоматически'),
          ),
        ],
      ),
      footer: PrimaryButton(
        label: 'Сохранить',
        loading: _saving,
        onPressed: targets == null ? null : _save,
      ),
    );
  }
}

/// «Снизить вес до 70 кг» и т. п.
String goalSummary(Map data) {
  final goal = Goal.values.where((g) => g.wire == data['goal']).firstOrNull;
  if (goal == null) return 'Не выбрана';
  final target = (data['targetWeight'] as num?)?.toDouble();
  if (goal == Goal.maintain || target == null) return goal.label;
  final kg = target
      .toStringAsFixed(target % 1 == 0 ? 0 : 1)
      .replaceAll('.', ',');
  return '${goal.label} до $kg кг';
}
