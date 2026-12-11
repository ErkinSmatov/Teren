import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Темп изменения веса, кг в неделю.
class RateStep extends StatelessWidget {
  const RateStep({
    super.key,
    required this.rate,
    required this.weightKg,
    required this.targetWeightKg,
    required this.onChanged,
  });

  final double rate;
  final double weightKg;
  final double targetWeightKg;
  final ValueChanged<double> onChanged;

  static const min = 0.1;
  static const max = 1.5;
  static const recommended = 0.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final weeks = ((weightKg - targetWeightKg).abs() / rate).ceil();
    final hint = rate > 1.0
        ? 'Быстро. Держать такой темп тяжело'
        : rate < 0.3
        ? 'Медленно, но легко удержать'
        : 'Комфортный темп';

    return Column(
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: rate.toStringAsFixed(1).replaceAll('.', ','),
                style: AppTheme.numeric(size: 56),
              ),
              TextSpan(
                text: ' кг в неделю',
                style: TextStyle(fontSize: 20, color: c.mutedForeground),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(hint, style: TextStyle(fontSize: 15, color: c.accentText)),
        const SizedBox(height: 24),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: c.primary,
            inactiveTrackColor: c.secondary.withValues(alpha: 0.4),
            thumbColor: c.foreground,
            trackHeight: 6,
          ),
          child: Slider(
            value: rate,
            min: min,
            max: max,
            divisions: 14,
            onChanged: (v) => onChanged(double.parse(v.toStringAsFixed(1))),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.base,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            'Цель через ~$weeks ${_weeksWord(weeks)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  static String _weeksWord(int n) {
    final mod10 = n % 10, mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return 'неделю';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'недели';
    }
    return 'недель';
  }
}
