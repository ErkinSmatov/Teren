import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/surface_card.dart';

/// Пустой блок: иконка «добавить» и подсказка. Без [onTap] — только текст.
class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({super.key, required this.text, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        spacing: 8,
        children: [
          if (onTap != null)
            Icon(
              LucideIcons.circleFadingPlus,
              size: 28,
              color: c.mutedForeground,
            ),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: c.mutedForeground.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
    return SizedBox(
      width: double.infinity,
      child: onTap == null ? content : Pressable(onTap: onTap, child: content),
    );
  }
}
