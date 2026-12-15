import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/health_providers.dart';
import '../domain/blood_pressure.dart';
import 'widgets/measurement_time_field.dart';

/// Ввод показания тонометра.
class AddBloodPressureScreen extends ConsumerStatefulWidget {
  const AddBloodPressureScreen({super.key});

  @override
  ConsumerState<AddBloodPressureScreen> createState() =>
      _AddBloodPressureScreenState();
}

class _AddBloodPressureScreenState
    extends ConsumerState<AddBloodPressureScreen> {
  final _systolic = TextEditingController();
  final _diastolic = TextEditingController();
  final _pulse = TextEditingController();
  DateTime? _time;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final t in [_systolic, _diastolic, _pulse]) {
      t.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _systolic.dispose();
    _diastolic.dispose();
    _pulse.dispose();
    super.dispose();
  }

  int? _int(TextEditingController t) => int.tryParse(t.text.trim());

  Future<void> _save(int systolic, int diastolic, int? pulse) async {
    setState(() => _saving = true);
    try {
      await ref
          .read(healthApiProvider)
          .addBloodPressure(
            systolic: systolic,
            diastolic: diastolic,
            pulse: pulse,
            recordedAt: _time,
          );
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        showToast(context, 'Не удалось сохранить показание', error: true);
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final systolic = _int(_systolic);
    final diastolic = _int(_diastolic);
    final pulse = _int(_pulse);
    final pulseFilled = _pulse.text.trim().isNotEmpty;
    final ready = systolic != null && diastolic != null;
    final error = ready
        ? bloodPressureError(
            systolic,
            diastolic,
            pulseFilled ? pulse ?? -1 : null,
          )
        : null;

    return AppScreen(
      title: 'Давление',
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenTitle(
              title: 'Новое показание',
              description: 'Введите числа с экрана тонометра',
            ),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: _NumberField(
                    controller: _systolic,
                    label: 'Верхнее',
                    hint: '120',
                    autofocus: true,
                  ),
                ),
                Expanded(
                  child: _NumberField(
                    controller: _diastolic,
                    label: 'Нижнее',
                    hint: '80',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _NumberField(
              controller: _pulse,
              label: 'Пульс, необязательно',
              hint: '70',
              suffix: 'уд/мин',
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10, left: 4),
                child: Text(
                  error,
                  style: TextStyle(fontSize: 13, color: context.colors.red),
                ),
              ),
            const SizedBox(height: 20),
            MeasurementTimeField(
              value: _time,
              onChanged: (t) => setState(() => _time = t),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      footer: PrimaryButton(
        label: 'Сохранить',
        loading: _saving,
        onPressed: ready && error == null
            ? () => _save(systolic, diastolic, pulseFilled ? pulse : null)
            : null,
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.hint,
    this.suffix = 'мм рт. ст.',
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final String suffix;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: c.mutedForeground),
          ),
        ),
        TextField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: c.mutedForeground),
            suffixText: suffix,
            suffixStyle: TextStyle(fontSize: 12, color: c.mutedForeground),
            filled: true,
            fillColor: c.base,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }
}
