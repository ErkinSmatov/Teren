import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/convex/convex_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/widgets/placeholder_screen.dart';
import '../../reports/export_report.dart';

/// Профиль и настройки. Перенос с новым дизайном — фаза G.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlaceholderScreen(
      icon: LucideIcons.circleUser,
      title: 'Профиль',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Временный вход, пока настройки не перенесены (фаза G).
          TextButton.icon(
            onPressed: () => context.push(Routes.healthSettings),
            icon: const Icon(LucideIcons.heartPulse, size: 18),
            label: const Text('Здоровье'),
          ),
          TextButton.icon(
            onPressed: () => context.push(Routes.badges),
            icon: const Icon(LucideIcons.trophy, size: 18),
            label: const Text('Достижения'),
          ),
          TextButton.icon(
            onPressed: () => exportMonthlyReport(context, ref),
            icon: const Icon(LucideIcons.fileText, size: 18),
            label: const Text('Отчёт за месяц (PDF)'),
          ),
          TextButton(
            onPressed: () => ref.read(convexClientProvider).logout(),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
  }
}
