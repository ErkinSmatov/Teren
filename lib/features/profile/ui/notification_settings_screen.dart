import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../data/profile_providers.dart';
import '../data/settings_api.dart';
import 'widgets/settings_list.dart';

/// Какие напоминания присылать. Флаги хранятся в профиле на сервере.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  static const _items = [
    (
      'weighInRemindersEnabled',
      LucideIcons.scale,
      'Взвешивание раз в неделю',
      'В воскресенье утром, если вес не обновлялся 7 дней',
    ),
    (
      'mealRemindersEnabled',
      LucideIcons.utensils,
      'Записать еду',
      'Если к 9:00, 14:00 или 20:00 нет записей. Не больше двух в день',
    ),
    (
      'retentionRemindersEnabled',
      LucideIcons.heart,
      'Когда давно не заходили',
      'Через 3, 7 и 14 дней без входа',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final profile = ref.watch(profileProvider).value;
    return AppScreen(
      title: 'Уведомления',
      body: SettingsGroup([
        for (final (key, icon, text, caption) in _items)
          SettingsItem(
            icon,
            text,
            () => _toggle(context, ref, key, !(profile?[key] as bool? ?? true)),
            caption: caption,
            trailing: Switch.adaptive(
              value: profile?[key] as bool? ?? true,
              activeTrackColor: c.primary,
              onChanged: profile == null
                  ? null
                  : (v) => _toggle(context, ref, key, v),
            ),
          ),
      ]),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    String key,
    bool value,
  ) async {
    try {
      await ref.read(settingsApiProvider).updateProfile({key: value});
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'Не удалось сохранить', error: true);
      }
    }
  }
}
