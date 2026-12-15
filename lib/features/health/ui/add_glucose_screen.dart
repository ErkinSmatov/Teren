import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../onboarding/ui/steps/choice_step.dart';
import '../data/health_providers.dart';
import '../domain/glucose.dart';

/// Ввод показания глюкометра.
class AddGlucoseScreen extends ConsumerStatefulWidget {
  const AddGlucoseScreen({super.key});

  @override
  ConsumerState<AddGlucoseScreen> createState() => _AddGlucoseScreenState();
}

class _AddGlucoseScreenState extends ConsumerState<AddGlucoseScreen> {
  final _text = TextEditingController();
  GlucoseUnit? _unit;
  GlucoseContext? _context;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  double? get _value => double.tryParse(_text.text.trim().replaceAll(',', '.'));

  Future<void> _save(GlucoseUnit unit) async {
    final value = _value;
    if (value == null || !unit.isValid(value)) return;
    setState(() => _saving = true);
    try {
      await ref.read(healthApiProvider).addGlucose(value, unit, _context);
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
    final c = context.colors;
    // Пока человек не выбрал сам — единица его прошлых показаний.
    final unit =
        _unit ?? ref.watch(lastGlucoseUnitProvider) ?? GlucoseUnit.mmol;
    final value = _value;
    final empty = _text.text.trim().isEmpty;
    final error = empty || (value != null && unit.isValid(value))
        ? null
        : 'Допустимо от ${formatGlucose(unit.min, unit)} '
              'до ${formatGlucose(unit.max, unit)} ${unit.label}';

    return AppScreen(
      title: 'Сахар',
      body: GestureDetector(
        // У цифровой клавиатуры iOS нет «Готово»: прячем её тапом по фону.
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenTitle(
              title: 'Новое показание',
              description: 'Введите число с экрана глюкометра',
            ),
            TextField(
              controller: _text,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: unit == GlucoseUnit.mmol ? '5,5' : '100',
                hintStyle: TextStyle(color: c.mutedForeground),
                suffixText: unit.label,
                errorText: error,
                filled: true,
                fillColor: c.base,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(18),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: _UnitSwitch(
                value: unit,
                onChanged: (u) => setState(() => _unit = u),
              ),
            ),
            const SizedBox(height: 28),
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 12),
              child: Text(
                'Когда измеряли?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            ChoiceStep<GlucoseContext>(
              options: [
                for (final g in GlucoseContext.values) ChoiceOption(g, g.label),
              ],
              selected: _context,
              onSelect: (g) {
                FocusScope.of(context).unfocus();
                setState(() => _context = g);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      footer: PrimaryButton(
        label: 'Сохранить',
        loading: _saving,
        onPressed: value != null && unit.isValid(value)
            ? () => _save(unit)
            : null,
      ),
    );
  }
}

/// Переключатель ммоль/л ↔ мг/дл.
class _UnitSwitch extends StatelessWidget {
  const _UnitSwitch({required this.value, required this.onChanged});

  final GlucoseUnit value;
  final ValueChanged<GlucoseUnit> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final u in GlucoseUnit.values)
            Semantics(
              selected: u == value,
              button: true,
              child: GestureDetector(
                onTap: () => onChanged(u),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: u == value ? c.base : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    u.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: u == value ? c.foreground : c.mutedForeground,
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
