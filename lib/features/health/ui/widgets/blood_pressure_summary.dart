import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../../home/ui/widgets/home_empty_state.dart';
import '../../domain/blood_pressure.dart';
import 'blood_pressure_chart.dart';
import 'section_header.dart';

/// Блок «Давление» на главной: график дня и три последних показания.
class BloodPressureSummary extends StatelessWidget {
  const BloodPressureSummary({
    super.key,
    required this.readings,
    this.onOpenLog,
    this.onAdd,
  });

  /// Показания выбранного дня, новые сверху.
  final List<BloodPressureReading> readings;
  final VoidCallback? onOpenLog;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final card = SurfaceCard(
      child: readings.isEmpty
          ? HomeEmptyState(
              text: onAdd == null
                  ? 'Пока нет показаний'
                  : 'Добавьте показание, чтобы увидеть его здесь…',
              onTap: onAdd,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                BloodPressureChart(readings: readings),
                for (final r in readings.take(3)) BloodPressureRow(reading: r),
              ],
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: 'Давление', onAll: onOpenLog),
        if (readings.isEmpty)
          card
        else
          Pressable(label: 'Журнал давления', onTap: onOpenLog, child: card),
      ],
    );
  }
}

/// Строка показания: «120/80», пульс и время.
class BloodPressureRow extends StatelessWidget {
  const BloodPressureRow({super.key, required this.reading, this.time});

  final BloodPressureReading reading;

  /// Подпись справа; по умолчанию время «HH:mm».
  final String? time;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      spacing: 12,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: c.muted, shape: BoxShape.circle),
          child: Icon(LucideIcons.heartPulse, size: 16, color: c.red),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                '${reading.systolic}/${reading.diastolic}',
                style: AppTheme.numeric(size: 16),
              ),
              if (reading.pulse != null)
                Text(
                  'Пульс ${reading.pulse}',
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
            ],
          ),
        ),
        Text(
          time ?? hhmm(reading.recordedAt),
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
      ],
    );
  }
}
