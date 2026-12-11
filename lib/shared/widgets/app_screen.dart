import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Каркас вложенного экрана: шапка с «назад» и заголовком,
/// прокручиваемое тело и закреплённая кнопка снизу над клавиатурой.
class AppScreen extends StatelessWidget {
  const AppScreen({
    super.key,
    required this.title,
    required this.body,
    this.footer,
    this.actions = const [],
    this.onBack,
    this.scrollable = true,
  });

  final String title;
  final Widget body;
  final Widget? footer;
  final List<Widget> actions;

  /// По умолчанию — обычный возврат назад.
  final VoidCallback? onBack;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: body,
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: Row(
                children: [
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: onBack ?? () => context.pop(),
                    icon: const Icon(LucideIcons.chevronLeft),
                    tooltip: 'Назад',
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  // Симметрия с кнопкой «назад», чтобы заголовок был по центру.
                  SizedBox(
                    width: 52,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: actions,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
            Expanded(
              child: scrollable
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.only(top: 8, bottom: 24),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: content,
                    )
                  : content,
            ),
            if (footer != null)
              Container(
                color: c.background,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}

/// Крупный заголовок экрана с подписью.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle({super.key, required this.title, this.description});

  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
          if (description != null)
            Text(
              description!,
              style: TextStyle(fontSize: 15, color: c.mutedForeground),
            ),
        ],
      ),
    );
  }
}

/// Короткое уведомление внизу экрана.
void showToast(BuildContext context, String text, {bool error = false}) {
  final c = context.colors;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? c.destructive : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
}
