import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/format/ru_date.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/surface_card.dart';
import '../data/health_providers.dart';
import '../domain/glucose.dart';
import 'widgets/blood_pressure_chart.dart';
import 'widgets/blood_pressure_summary.dart';

String _when(DateTime t) => '${dayMonth(t)}, ${hhmm(t)}';

/// Журнал сахара: все показания, новые сверху.
class GlucoseLogScreen extends ConsumerWidget {
  const GlucoseLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(allGlucoseProvider);
    final api = ref.read(healthApiProvider);
    return _LogScreen(
      title: 'Сахар',
      onAdd: () => context.push(Routes.addGlucose),
      loading: !async.hasValue,
      children: [
        for (final r in async.value ?? const <GlucoseReading>[])
          _Row(
            key: ValueKey(r.id),
            icon: LucideIcons.droplet,
            iconColor: context.colors.blue,
            title: '${formatGlucose(r.value, r.unit)} ${r.unit.label}',
            subtitle: [
              _when(r.recordedAt),
              ?r.context?.label,
              if (r.source == GlucoseSource.healthkit) 'Apple Health',
              if (r.source == GlucoseSource.healthconnect) 'Health Connect',
            ].join(' · '),
            alarm: r.outOfRange,
            onDelete: () => api.deleteGlucose(r.id),
          ),
      ],
    );
  }
}

/// Журнал давления: все показания, новые сверху.
class BloodPressureLogScreen extends ConsumerWidget {
  const BloodPressureLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(allBloodPressureProvider);
    final api = ref.read(healthApiProvider);
    return _LogScreen(
      title: 'Давление',
      onAdd: () => context.push(Routes.addBloodPressure),
      loading: !async.hasValue,
      children: [
        for (final r in async.value ?? const [])
          _Deletable(
            key: ValueKey(r.id),
            onDelete: () => api.deleteBloodPressure(r.id),
            child: SurfaceCard(
              child: BloodPressureRow(reading: r, time: _when(r.recordedAt)),
            ),
          ),
      ],
    );
  }
}

class _LogScreen extends StatelessWidget {
  const _LogScreen({
    required this.title,
    required this.onAdd,
    required this.loading,
    required this.children,
  });

  final String title;
  final VoidCallback onAdd;
  final bool loading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScreen(
      title: title,
      actions: [
        IconButton(
          tooltip: 'Добавить',
          onPressed: onAdd,
          icon: Icon(LucideIcons.plus, color: c.foreground, size: 22),
        ),
      ],
      body: loading
          ? const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            )
          : children.isEmpty
          ? Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Text(
                'Пока нет ни одного показания…',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.mutedForeground),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  'Смахните влево, чтобы удалить',
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
                ...children,
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onDelete,
    this.alarm = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool alarm;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Deletable(
      onDelete: onDelete,
      child: SurfaceCard(
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: c.muted, shape: BoxShape.circle),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: c.mutedForeground),
                  ),
                ],
              ),
            ),
            if (alarm)
              Tooltip(
                message: 'Вне нормы',
                child: Icon(LucideIcons.triangleAlert, size: 18, color: c.red),
              ),
          ],
        ),
      ),
    );
  }
}

/// Смахивание влево с подтверждением удаления.
class _Deletable extends StatelessWidget {
  const _Deletable({super.key, required this.onDelete, required this.child});

  final Future<void> Function() onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Dismissible(
      key: key ?? UniqueKey(),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: c.destructive,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Icon(LucideIcons.trash2, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Удалить показание?'),
            content: const Text('Это нельзя отменить.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Отмена'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: c.destructive),
                child: const Text('Удалить'),
              ),
            ],
          ),
        );
        if (ok != true) return false;
        try {
          await onDelete();
          return true;
        } catch (_) {
          if (context.mounted) {
            showToast(context, 'Не удалось удалить', error: true);
          }
          return false;
        }
      },
      child: child,
    );
  }
}
