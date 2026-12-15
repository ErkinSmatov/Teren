import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/badge_providers.dart';
import '../domain/badges.dart';
import 'badges_screen.dart';

/// Следит за новыми достижениями и показывает поздравление поверх
/// приложения. После закрытия значок помечается показанным.
class BadgeCelebrationHost extends ConsumerStatefulWidget {
  const BadgeCelebrationHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BadgeCelebrationHost> createState() =>
      _BadgeCelebrationHostState();
}

class _BadgeCelebrationHostState extends ConsumerState<BadgeCelebrationHost> {
  String? _shownId;

  void _onBadge(EarnedBadge? badge) {
    if (badge == null || badge.id == _shownId) return;
    _shownId = badge.id;
    final definition = badge.definition;
    if (definition == null) {
      // Порог убрали из кода после выдачи — просто отмечаем.
      markBadgeSeen(ref, badge.id);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Закрыть',
        barrierColor: const Color(0x80000000),
        transitionDuration: const Duration(milliseconds: 200),
        transitionBuilder: (_, anim, _, child) {
          final t = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: t,
            child: ScaleTransition(
              scale: Tween(begin: 0.9, end: 1.0).animate(t),
              child: child,
            ),
          );
        },
        pageBuilder: (context, _, _) => _CelebrationCard(definition),
      );
      if (mounted) await markBadgeSeen(ref, badge.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(unseenBadgeProvider, (_, next) => _onBadge(next));
    // Значок мог прийти до первой подписки слушателя.
    _onBadge(ref.read(unseenBadgeProvider));
    return widget.child;
  }
}

class _CelebrationCard extends StatelessWidget {
  const _CelebrationCard(this.definition);

  final BadgeDefinition definition;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Material(
          color: c.base,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (_, s, child) =>
                      Transform.scale(scale: s, child: child),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: c.orange,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      badgeIcon(definition.type),
                      size: 44,
                      color: c.base,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Новое достижение!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Text(
                  '${definition.name} — ${definition.description}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: c.mutedForeground),
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  label: 'Отлично',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
