import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Плашка-предупреждение: иконка и текст на бледном фоне того же цвета.
class WarningBadge extends StatelessWidget {
  const WarningBadge({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(LucideIcons.triangleAlert, size: 14, color: color),
          Text(text, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    ),
  );
}
