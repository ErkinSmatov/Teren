import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/format/ru_date.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/surface_card.dart';
import '../data/badge_providers.dart';
import '../domain/badges.dart';

/// «Достижения»: все значки сеткой, полученные — цветные, с датой.
class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final earned = ref.watch(earnedBadgesProvider).value;

    return AppScreen(
      title: 'Достижения',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (earned != null && earned.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  const Text(
                    'Пока нет достижений',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Записывайте приёмы пищи и держите серию — первый значок '
                    'не за горами',
                    style: TextStyle(fontSize: 16, color: c.mutedForeground),
                  ),
                ],
              ),
            ),
          LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 16) / 2;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final d in badgeDefinitions)
                    SizedBox(
                      width: w,
                      child: BadgeTile(
                        definition: d,
                        earnedAt: earned
                            ?.where((b) => b.definition == d)
                            .firstOrNull
                            ?.earnedAt,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

IconData badgeIcon(BadgeType type) =>
    type == BadgeType.streak ? LucideIcons.trophy : LucideIcons.utensils;

class BadgeTile extends StatelessWidget {
  const BadgeTile({super.key, required this.definition, this.earnedAt});

  final BadgeDefinition definition;
  final DateTime? earnedAt;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final earned = earnedAt != null;
    return Semantics(
      label:
          '${definition.name}. ${definition.description}. '
          '${earned ? 'Получено' : 'Ещё не получено'}',
      excludeSemantics: true,
      child: Opacity(
        opacity: earned ? 1 : 0.55,
        child: SurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                badgeIcon(definition.type),
                size: 32,
                color: earned ? c.orange : c.mutedForeground,
              ),
              const SizedBox(height: 8),
              Text(
                definition.name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: earned ? c.foreground : c.mutedForeground,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                definition.description,
                style: TextStyle(fontSize: 14, color: c.mutedForeground),
              ),
              if (earned) ...[
                const SizedBox(height: 4),
                Text(
                  '${dayMonth(earnedAt!)} ${earnedAt!.year}',
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
