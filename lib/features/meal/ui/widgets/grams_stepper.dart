import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

const _min = 1;
const _max = 1500;
const _step = 10;

/// Граммы: −/+ по 10 г, тап по числу — ввод с клавиатуры.
class GramsStepper extends StatefulWidget {
  const GramsStepper({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  State<GramsStepper> createState() => _GramsStepperState();
}

class _GramsStepperState extends State<GramsStepper> {
  bool _editing = false;
  late final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) _commit();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    final parsed = int.tryParse(_text.text) ?? _min;
    widget.onChanged(parsed.clamp(_min, _max));
    setState(() => _editing = false);
  }

  void _startEditing() {
    _text.text = '${widget.value}';
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget button(IconData icon, int delta, String label) => IconButton(
      tooltip: label,
      onPressed: () =>
          widget.onChanged((widget.value + delta).clamp(_min, _max)),
      icon: Icon(icon, size: 16),
      style: IconButton.styleFrom(
        backgroundColor: c.background,
        fixedSize: const Size(44, 44),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        button(LucideIcons.minus, -_step, 'Меньше'),
        SizedBox(
          width: 76,
          height: 44,
          child: _editing
              ? TextField(
                  controller: _text,
                  focusNode: _focus,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  onSubmitted: (_) => _commit(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    suffixText: 'г',
                  ),
                )
              : TextButton(
                  onPressed: _startEditing,
                  style: TextButton.styleFrom(foregroundColor: c.foreground),
                  child: Text(
                    '${widget.value} г',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
        ),
        button(LucideIcons.plus, _step, 'Больше'),
      ],
    );
  }
}
