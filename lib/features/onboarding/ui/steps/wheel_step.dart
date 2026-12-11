import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Барабан чисел (рост, вес) с крупным значением сверху.
class WheelStep extends StatefulWidget {
  const WheelStep({
    super.key,
    required this.min,
    required this.max,
    required this.step,
    required this.value,
    required this.unit,
    required this.onChanged,
    this.decimals = 0,
  });

  final double min;
  final double max;
  final double step;
  final double value;
  final String unit;
  final int decimals;
  final ValueChanged<double> onChanged;

  @override
  State<WheelStep> createState() => _WheelStepState();
}

class _WheelStepState extends State<WheelStep> {
  late final List<double> _values = [
    for (var v = widget.min; v <= widget.max + 1e-9; v += widget.step)
      double.parse(v.toStringAsFixed(2)),
  ];
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: _indexOf(widget.value));

  int _indexOf(double v) {
    var best = 0;
    for (var i = 0; i < _values.length; i++) {
      if ((_values[i] - v).abs() < (_values[best] - v).abs()) best = i;
    }
    return best;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _fmt(double v) =>
      v.toStringAsFixed(widget.decimals).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: _fmt(widget.value),
                style: AppTheme.numeric(size: 56),
              ),
              TextSpan(
                text: ' ${widget.unit}',
                style: TextStyle(fontSize: 20, color: c.mutedForeground),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          // Плашка выбора рисуется ПОД барабаном: selectionOverlay
          // в CupertinoPicker кладётся поверх элементов и закрывает значение.
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: c.base,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              CupertinoPicker(
                scrollController: _controller,
                itemExtent: 44,
                backgroundColor: const Color(0x00000000),
                selectionOverlay: const SizedBox.shrink(),
                onSelectedItemChanged: (i) {
                  HapticFeedback.selectionClick();
                  widget.onChanged(_values[i]);
                },
                children: [
                  for (final v in _values)
                    Center(
                      child: Text(
                        _fmt(v),
                        style: TextStyle(fontSize: 22, color: c.foreground),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
