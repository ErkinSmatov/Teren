import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Заголовок блока на главной с подчёркнутой ссылкой «Все» справа.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.onAll});

  final String title;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
          if (onAll != null)
            Semantics(
              button: true,
              label: '$title: все показания',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onAll,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    'Все',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationColor: c.foreground,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
