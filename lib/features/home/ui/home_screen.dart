import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/convex/convex_providers.dart';
import '../../../shared/widgets/placeholder_screen.dart';

/// Главный экран. Сейчас проверяет живую подписку на профиль; дизайн — фаза D.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(
      convexQueryProvider(('profiles/getProfile:default', const {})),
    );
    return PlaceholderScreen(
      icon: LucideIcons.house,
      title: 'Главная',
      description: switch (profile) {
        AsyncData(:final value) =>
          value == null
              ? 'Профиль ещё не создан'
              : 'Профиль загружен из Convex',
        AsyncError(:final error) => 'Ошибка: $error',
        _ => 'Загрузка профиля…',
      },
    );
  }
}
