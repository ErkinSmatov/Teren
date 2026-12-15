import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/format/ru_date.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../health/domain/glucose.dart';
import '../data/observer_providers.dart';
import '../domain/observers.dart';
import 'access_logger.dart';

/// Сводка наблюдаемого по дням за последние 30 дней.
class ObservedHistoryScreen extends ConsumerWidget {
  const ObservedHistoryScreen({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final days = ref.watch(patientHistoryProvider(patientId));

    return AccessLogger(
      patientId: patientId,
      sections: const ['history'],
      child: AppScreen(
        title: 'История',
        body: switch (days) {
          AsyncData(:final value) when value.isEmpty => Padding(
            padding: const EdgeInsets.only(top: 64),
            child: Column(
              spacing: 8,
              children: [
                const Text(
                  'Пока нет данных',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                Text(
                  'За последние 30 дней записей не найдено.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
              ],
            ),
          ),
          AsyncData(:final value) => Column(
            spacing: 12,
            children: [
              for (final d in value) _DayCard(d),
              const SizedBox(height: 12),
            ],
          ),
          AsyncError() => const Padding(
            padding: EdgeInsets.only(top: 64),
            child: Text(
              'Нет доступа к данным. Возможно, доступ отозвали.',
              textAlign: TextAlign.center,
            ),
          ),
          _ => const Padding(
            padding: EdgeInsets.only(top: 64),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard(this.day);

  final PatientHistoryDay day;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final parts = day.date.split('-').map(int.parse).toList();
    final date = DateTime(parts[0], parts[1], parts[2]);
    final g = day.glucose;
    String fmt(num v) => g == null ? '' : formatGlucose(v.toDouble(), g.unit);
    final steps = day.steps;
    final km = day.distanceMeters == null
        ? null
        : (day.distanceMeters! / 1000).round();
    final activity = steps == null
        ? '—'
        : km == null
        ? _thousands(steps)
        : '${_thousands(steps)} / $km км';

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(
            weekdayDayMonth(date),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              Expanded(child: _Cell('Калории', '${day.calories}')),
              Expanded(flex: 2, child: _Cell('Активность', activity)),
              Expanded(
                child: _Cell(
                  'Глюкоза',
                  g == null ? '—' : fmt(g.average),
                  end: true,
                ),
              ),
            ],
          ),
          if (g != null)
            Text(
              'Глюкоза: ${fmt(g.min)}–${fmt(g.max)} ${g.unit.label}',
              style: TextStyle(fontSize: 12, color: c.mutedForeground),
            ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.label, this.value, {this.end = false});

  final String label;
  final String value;
  final bool end;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
    spacing: 2,
    children: [
      Text(
        label,
        style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
      ),
      Text(value, style: AppTheme.numeric(size: 16)),
    ],
  );
}

String _thousands(int v) =>
    v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');
