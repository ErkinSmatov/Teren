import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../data/home_providers.dart';

/// Приветствие, вход в наблюдение и серия дней.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final name = ref.watch(userNameProvider);
    final streak = ref.watch(streakProvider);
    final requests = ref.watch(incomingRequestsCountProvider);

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name == null ? 'Привет!' : '$name, привет!',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
          Pressable(
            label: requests > 0
                ? 'Наблюдение, новых запросов: $requests'
                : 'Открыть наблюдение',
            onTap: () => context.go(Routes.maps),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GlassPill(
                  child: Icon(LucideIcons.eye, size: 20, color: c.foreground),
                ),
                if (requests > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.destructive,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        requests > 9 ? '9+' : '$requests',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pressable(
            label: 'Серия дней: $streak',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Календарь серии — скоро')),
            ),
            child: GlassPill(
              minWidth: 56,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 4,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 20,
                    color: c.orange,
                  ),
                  Text('$streak', style: AppTheme.numeric(size: 16)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
