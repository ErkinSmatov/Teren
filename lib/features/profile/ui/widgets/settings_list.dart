import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Группа строк настроек на светлой подложке с разделителями.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup(this.items, {super.key});

  final List<SettingsItem> items;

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

/// Строка настроек: иконка, текст, подпись и стрелка или свой виджет справа.
class SettingsItem extends StatelessWidget {
  const SettingsItem(
    this.icon,
    this.text,
    this.onTap, {
    this.trailing,
    this.caption,
    this.destructive = false,
    super.key,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final Widget? trailing;
  final String? caption;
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(text, style: TextStyle(fontSize: 16, color: color)),
                  if (caption != null)
                    Text(
                      caption!,
                      style: TextStyle(fontSize: 13, color: c.mutedForeground),
                    ),
                ],
              ),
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
