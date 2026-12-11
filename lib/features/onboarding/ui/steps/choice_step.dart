import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Вариант ответа в списке.
class ChoiceOption<T> {
  const ChoiceOption(this.value, this.label, [this.hint]);
  final T value;
  final String label;
  final String? hint;
}

/// Список карточек с одним выбором.
class ChoiceStep<T> extends StatelessWidget {
  const ChoiceStep({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<ChoiceOption<T>> options;
  final T? selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 10,
      children: [
        for (final o in options)
          _ChoiceCard(
            label: o.label,
            hint: o.hint,
            isSelected: o.value == selected,
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(o.value);
            },
          ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.label,
    required this.hint,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String? hint;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = isSelected ? c.primaryForeground : c.foreground;
    return Semantics(
      selected: isSelected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: isSelected ? c.primary : c.base,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                    if (hint != null)
                      Text(
                        hint!,
                        style: TextStyle(
                          fontSize: 13,
                          color: isSelected
                              ? c.primaryForeground.withValues(alpha: 0.7)
                              : c.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              AnimatedOpacity(
                opacity: isSelected ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: Icon(Icons.check_rounded, color: fg, size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
