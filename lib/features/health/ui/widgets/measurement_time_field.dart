import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoDatePicker,
        CupertinoTheme,
        CupertinoThemeData,
        CupertinoTextThemeData;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/format/ru_date.dart';
import '../../../../shared/widgets/surface_card.dart';
import 'blood_pressure_chart.dart';

/// «Когда измеряли»: по умолчанию «Сейчас», по нажатию — колесо
/// даты и времени за последние 30 дней. null — сейчас.
class MeasurementTimeField extends StatelessWidget {
  const MeasurementTimeField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  String get _summary {
    final v = value;
    if (v == null) return 'Сейчас';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(v.year, v.month, v.day);
    final d = today.difference(day).inDays;
    final date = d == 0 ? 'Сегодня' : (d == 1 ? 'Вчера' : dayMonth(v));
    return '$date, ${hhmm(v)}';
  }

  Future<void> _pick(BuildContext context) async {
    final c = context.colors;
    final now = DateTime.now();
    var picked = value ?? now;
    final result = await showModalBottomSheet<DateTime?>(
      context: context,
      backgroundColor: c.background,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 220,
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(
                        fontSize: 20,
                        color: c.foreground,
                      ),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    initialDateTime: picked,
                    minimumDate: now.subtract(const Duration(days: 30)),
                    maximumDate: now,
                    use24hFormat: true,
                    onDateTimeChanged: (v) => picked = v,
                  ),
                ),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, now),
                      style: TextButton.styleFrom(
                        foregroundColor: c.foreground,
                      ),
                      child: const Text('Сейчас'),
                    ),
                  ),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, picked),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: c.primaryForeground,
                      ),
                      child: const Text('Готово'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null) return;
    // Минуту назад и ближе — это «сейчас»: время возьмёт сервер.
    final fresh = DateTime.now().difference(result).inMinutes < 1;
    onChanged(fresh ? null : result);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      label: 'Время измерения: $_summary',
      onTap: () => _pick(context),
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          spacing: 10,
          children: [
            Icon(LucideIcons.clock, size: 18, color: c.mutedForeground),
            const Expanded(
              child: Text(
                'Время измерения',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              _summary,
              style: TextStyle(fontSize: 15, color: c.mutedForeground),
            ),
          ],
        ),
      ),
    );
  }
}
