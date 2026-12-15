import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/format/ru_date.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../onboarding/ui/steps/wheel_step.dart';
import '../data/profile_providers.dart';
import '../data/settings_api.dart';

/// Новый вес: цели по калориям и БЖУ пересчитываются сразу.
class WeighInScreen extends ConsumerStatefulWidget {
  const WeighInScreen({super.key});

  @override
  ConsumerState<WeighInScreen> createState() => _WeighInScreenState();
}

class _WeighInScreenState extends ConsumerState<WeighInScreen> {
  double? _weight;
  var _saving = false;

  Future<void> _save(Map data) async {
    final weight = _weight ?? (data['weight'] as num?)?.toDouble();
    if (weight == null || _saving) return;
    setState(() => _saving = true);
    final api = ref.read(settingsApiProvider);
    try {
      final targets = await api.computeTargets(
        targetsArgsFrom(data, weightKg: weight),
      );
      await api.updateProfile({
        'data': {...data, 'weight': weight},
        'targets': targets,
        'weightUpdatedAt': DateTime.now().millisecondsSinceEpoch.toDouble(),
      });
      if (!mounted) return;
      showToast(context, 'Вес обновлён, цели пересчитаны');
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(
        context,
        'Не удалось сохранить вес. Попробуйте ещё раз',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(profileProvider).value?['data'] as Map?;
    final history = ref.watch(weightHistoryProvider).value ?? const [];
    final current = (data?['weight'] as num?)?.toDouble();
    final weight = _weight ?? current;

    return AppScreen(
      title: 'Обновить вес',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (history.length >= 2) ...[
            _WeightChart(history),
            const SizedBox(height: 24),
          ],
          if (weight != null)
            WheelStep(
              min: 30,
              max: 300,
              step: 0.1,
              decimals: 1,
              value: weight,
              unit: 'кг',
              onChanged: (v) => setState(() => _weight = v),
            ),
          const SizedBox(height: 16),
          Text(
            'Цели по калориям и БЖУ пересчитаются автоматически',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: context.colors.mutedForeground,
            ),
          ),
        ],
      ),
      footer: PrimaryButton(
        label: 'Сохранить вес',
        loading: _saving,
        // Тот же вес тоже сохраняем: это отметка еженедельного взвешивания.
        onPressed: data == null ? null : () => _save(data),
      ),
    );
  }
}

/// Линия веса по записям с подписями крайних значений.
class _WeightChart extends StatelessWidget {
  const _WeightChart(this.entries);

  final List<WeightEntry> entries;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    String kg(double v) => '${v.toStringAsFixed(1).replaceAll('.', ',')} кг';
    final first = entries.first;
    final last = entries.last;
    final diff = last.weightKg - first.weightKg;
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'История веса',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${diff > 0
                    ? '+'
                    : diff < 0
                    ? '−'
                    : ''}${kg(diff.abs())}',
                style: TextStyle(fontSize: 14, color: c.mutedForeground),
              ),
            ],
          ),
          SizedBox(
            height: 100,
            width: double.infinity,
            child: CustomPaint(
              painter: _LinePainter(
                [for (final e in entries) e.weightKg],
                c.primary,
                c.foreground.withValues(alpha: 0.08),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${dayMonth(first.recordedAt)} · ${kg(first.weightKg)}',
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ),
              Text(
                '${dayMonth(last.recordedAt)} · ${kg(last.weightKg)}',
                style: TextStyle(fontSize: 12, color: c.mutedForeground),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.values, this.color, this.grid);

  final List<double> values;
  final Color color;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce((a, b) => a < b ? a : b) - 0.5;
    final hi = values.reduce((a, b) => a > b ? a : b) + 0.5;
    Offset at(int i) => Offset(
      size.width * i / (values.length - 1),
      size.height * (1 - (values[i] - lo) / (hi - lo)),
    );
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k <= 2; k++) {
      final y = size.height * k / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(at(values.length - 1), 5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.values != values;
}
