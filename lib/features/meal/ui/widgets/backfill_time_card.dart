import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSlidingSegmentedControl;
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/format/ru_date.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../domain/backfill.dart';

/// Когда съели блюдо, если его записывают в прошлый день.
class BackfillTimeCard extends StatelessWidget {
  const BackfillTimeCard({
    super.key,
    required this.day,
    required this.slot,
    required this.time,
    required this.onSlot,
    required this.onTime,
  });

  final DateTime day;
  final MealSlot slot;
  final TimeOfDay time;
  final ValueChanged<MealSlot> onSlot;
  final ValueChanged<TimeOfDay> onTime;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            'Запись за ${dayMonth(day)}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          CupertinoSlidingSegmentedControl<MealSlot>(
            groupValue: slot,
            onValueChanged: (v) {
              if (v != null) onSlot(v);
            },
            children: {
              for (final s in MealSlot.values)
                s: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(s.label),
                ),
            },
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Время',
                  style: TextStyle(fontSize: 15, color: c.mutedForeground),
                ),
              ),
              TextButton(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: time,
                  );
                  if (picked != null) onTime(picked);
                },
                child: Text(
                  '$hh:$mm',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: c.foreground,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
