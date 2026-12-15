import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_mode.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/glow_card.dart';
import '../../badges/data/badge_providers.dart';
import '../../badges/ui/badges_screen.dart';
import '../../home/data/home_providers.dart';
import '../../reports/export_report.dart';
import '../data/settings_api.dart';

/// Вкладка «Профиль»: карточка с именем и последними значками,
/// затем настройки группами.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'Профиль',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
              ),
            ),
            const _ProfileHeader(),
            const SizedBox(height: 16),
            _Group([
              _Item(
                LucideIcons.chartPie,
                'Цели по БЖУ',
                () => context.push(Routes.macroTargets),
              ),
              _Item(
                LucideIcons.target,
                'Цель',
                () => context.push(Routes.changeGoal),
              ),
              _Item(
                LucideIcons.scale,
                'Обновить вес',
                () => context.push(Routes.weighIn),
              ),
              _Item(
                LucideIcons.heartPulse,
                'Здоровье',
                () => context.push(Routes.healthSettings),
              ),
              _Item(
                LucideIcons.trophy,
                'Достижения',
                () => context.push(Routes.badges),
              ),
            ]),
            const SizedBox(height: 12),
            _Group([
              _Item(
                LucideIcons.moon,
                'Тёмная тема',
                () => ref
                    .read(themeModeProvider.notifier)
                    .set(dark ? ThemeMode.light : ThemeMode.dark),
                trailing: Switch.adaptive(
                  value: dark,
                  activeTrackColor: c.primary,
                  onChanged: (v) => ref
                      .read(themeModeProvider.notifier)
                      .set(v ? ThemeMode.dark : ThemeMode.light),
                ),
              ),
              _Item(
                LucideIcons.fileDown,
                'Отчёт для врача (PDF)',
                () => exportMonthlyReport(context, ref),
              ),
            ]),
            const SizedBox(height: 12),
            _Group([
              _Item(
                LucideIcons.logOut,
                'Выйти',
                () => ref.read(settingsApiProvider).signOut(),
              ),
              _Item(
                LucideIcons.userX,
                'Удалить аккаунт',
                () => _deleteAccount(context, ref),
                destructive: true,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final ok = await confirmAction(
      context,
      title: 'Удалить аккаунт?',
      description:
          'Все ваши записи, фото и настройки будут удалены. Это действие '
          'нельзя отменить.',
      confirmLabel: 'Удалить',
    );
    if (!ok) return;
    try {
      await ref.read(settingsApiProvider).deleteAccount();
    } catch (_) {
      if (context.mounted) {
        showToast(
          context,
          'Не удалось удалить аккаунт. Попробуйте ещё раз',
          error: true,
        );
      }
    }
  }
}

class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final name = ref.watch(userNameProvider) ?? 'Гость';
    final badges = [...?ref.watch(earnedBadgesProvider).value]
      ..sort((a, b) => b.earnedAt.compareTo(a.earnedAt));
    final latest = badges.where((b) => b.definition != null).take(3).toList();

    return GlowCard(
      darkGlow: const Color(0xFF73887B),
      lightGlow: const Color(0x3873887B),
      radius: 32,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Row(
              spacing: 12,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: c.primaryForeground,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Изменить имя',
                  onPressed: () => context.push(Routes.editName),
                  icon: Icon(
                    LucideIcons.pencil,
                    size: 18,
                    color: c.mutedForeground,
                  ),
                ),
              ],
            ),
            if (latest.isEmpty)
              Text(
                'Пока нет достижений',
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              )
            else
              Row(
                spacing: 10,
                children: [
                  for (final b in latest)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 8,
                        ),
                        decoration: BoxDecoration(
                          color: c.muted.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          spacing: 6,
                          children: [
                            Icon(
                              badgeIcon(b.definition!.type),
                              size: 20,
                              color: c.orange,
                            ),
                            Text(
                              b.definition!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  for (var i = latest.length; i < 3; i++)
                    const Expanded(child: SizedBox()),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.items);

  final List<_Item> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.base,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 56,
                color: c.foreground.withValues(alpha: 0.06),
              ),
            item,
          ],
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(
    this.icon,
    this.text,
    this.onTap, {
    this.trailing,
    this.destructive = false,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = destructive ? c.destructive : c.foreground;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          spacing: 16,
          children: [
            Icon(icon, size: 22, color: color),
            Expanded(
              child: Text(text, style: TextStyle(fontSize: 16, color: color)),
            ),
            trailing ??
                Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: c.mutedForeground.withValues(alpha: 0.6),
                ),
          ],
        ),
      ),
    );
  }
}
