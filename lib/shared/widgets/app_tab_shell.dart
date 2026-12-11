import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/app_colors.dart';
import '../../features/add/add_options.dart';
import '../../core/router/app_router.dart';

/// Каркас с нижними вкладками: Главная, Карты, «+», Советы, Профиль.
/// Панель полупрозрачная: размытие + градиент к цвету фона.
class AppTabShell extends StatefulWidget {
  const AppTabShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  State<AppTabShell> createState() => _AppTabShellState();
}

class _AppTabShellState extends State<AppTabShell> {
  static const _barHeight = 60.0;

  bool _addOpen = false;

  void _toggleAdd() {
    HapticFeedback.lightImpact();
    setState(() => _addOpen = !_addOpen);
  }

  void _openOption(AddOption option) {
    setState(() => _addOpen = false);
    const ready = {Routes.describe, Routes.camera, Routes.favorites};
    if (ready.contains(option.route)) {
      context.push(option.route);
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('«${option.label}» — скоро')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = bottomInset > 0 ? bottomInset : 12.0;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          widget.shell,
          if (_addOpen)
            _AddOverlay(
              // TODO(фаза D): брать признак глюкометра из профиля.
              options: tabAddOptions(isGlucometer: true),
              onSelect: _openOption,
              onClose: _toggleAdd,
              bottomPadding: _barHeight + bottomPadding,
            ),
        ],
      ),
      // Высоту панели задаём явно: иначе Center внутри кнопки «+»
      // растягивает её на весь экран. Фон (размытие) обрезаем отдельно,
      // чтобы кнопка «+» могла выступать над панелью.
      bottomNavigationBar: SizedBox(
        height: _barHeight + bottomPadding,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          c.background.withValues(alpha: 0),
                          c.background.withValues(alpha: 0.9),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              top: 0,
              height: _barHeight,
              child: Row(
                children: [
                  _tab(0, LucideIcons.house, 'Главная'),
                  _tab(1, LucideIcons.idCardLanyard, 'Карты'),
                  Expanded(
                    child: _AddButton(isOpen: _addOpen, onTap: _toggleAdd),
                  ),
                  _tab(2, LucideIcons.messageSquareText, 'Советы'),
                  _tab(3, LucideIcons.circleUser, 'Профиль'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(int index, IconData icon, String label) {
    final c = context.colors;
    final selected = widget.shell.currentIndex == index;
    final color = selected
        ? c.foreground
        : c.mutedForeground.withValues(alpha: 0.5);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_addOpen) setState(() => _addOpen = false);
          // Повторное нажатие на активную вкладку возвращает к её началу.
          widget.shell.goBranch(index, initialLocation: selected);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Icon(icon, size: 20, color: color),
            Text(label, style: TextStyle(fontSize: 10, color: color)),
          ],
        ),
      ),
    );
  }
}

/// Круглая кнопка «+», приподнятая над панелью. Поворачивается в «×».
class _AddButton extends StatelessWidget {
  const _AddButton({required this.isOpen, required this.onTap});

  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Transform.translate(
      offset: const Offset(0, -16),
      child: Center(
        heightFactor: 1,
        child: Semantics(
          button: true,
          label: 'Добавить',
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: c.primary,
                shape: BoxShape.circle,
              ),
              child: AnimatedRotation(
                turns: isOpen ? 0.125 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  LucideIcons.plus,
                  size: 28,
                  color: c.primaryForeground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Затемнение и сетка вариантов добавления над панелью вкладок.
class _AddOverlay extends StatelessWidget {
  const _AddOverlay({
    required this.options,
    required this.onSelect,
    required this.onClose,
    required this.bottomPadding,
  });

  final List<AddOption> options;
  final ValueChanged<AddOption> onSelect;
  final VoidCallback onClose;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Positioned.fill(
      child: GestureDetector(
        onTap: onClose,
        child: ColoredBox(
          color: Colors.black.withValues(alpha: 0.5),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding + 16),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final o in options)
                    GestureDetector(
                      onTap: () => onSelect(o),
                      child: Container(
                        width: 104,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: c.base,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          spacing: 8,
                          children: [
                            Icon(o.icon, size: 24, color: c.accentText),
                            Text(o.label, style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
