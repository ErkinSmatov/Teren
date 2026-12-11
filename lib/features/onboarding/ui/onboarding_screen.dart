import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/convex/convex_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/placeholder_screen.dart';

/// Временный онбординг: только гостевой вход. Полный визард — фаза C.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _loading = false;

  Future<void> _continueAsGuest() async {
    setState(() => _loading = true);
    try {
      ref.read(convexAuthProvider).prepareSignIn('anonymous');
      await ref.read(convexClientProvider).login();
      // Роутер сам перейдёт на главную, когда состояние входа сменится.
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не удалось войти: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PlaceholderScreen(
      icon: LucideIcons.sparkles,
      title: 'Teren',
      description: 'Сфотографируйте еду, а мы посчитаем калории и БЖУ.',
      child: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: c.primary,
            foregroundColor: c.primaryForeground,
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: _loading ? null : _continueAsGuest,
          child: _loading
              ? SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.primaryForeground,
                  ),
                )
              : const Text('Начать'),
        ),
      ),
    );
  }
}
