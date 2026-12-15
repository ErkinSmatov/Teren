import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/meal_api.dart';
import '../data/meal_providers.dart';

/// Лимит текста совпадает с проверкой на бэкенде.
const _maxLength = 500;

/// «Исправить блюдо»: человек пишет, что ИИ понял не так,
/// и блюдо пересчитывается по тому же фото.
class FixMealScreen extends ConsumerStatefulWidget {
  const FixMealScreen({super.key, required this.mealId});

  final String mealId;

  @override
  ConsumerState<FixMealScreen> createState() => _FixMealScreenState();
}

class _FixMealScreenState extends ConsumerState<FixMealScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  bool _left = false;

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

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    context.pop();
  }

  Future<void> _send() async {
    final correction = _text.text.trim();
    if (correction.isEmpty || _sending) return;
    setState(() => _sending = true);
    // Пересчёт занимает до полуминуты. Ждать его здесь незачем:
    // как только блюдо ушло в обработку, возвращаемся к нему,
    // там уже видно, что оно считается.
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(mealApiProvider).correct(widget.mealId, correction);
      _leave();
    } on MealApiException catch (e) {
      if (_left) {
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      } else if (mounted) {
        showToast(context, e.message, error: true);
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    ref.listen(mealDetailsProvider(widget.mealId), (_, next) {
      final details = next.value;
      if (_sending && details != null && !details.isDone) _leave();
    });

    return AppScreen(
      title: 'Исправить блюдо',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenTitle(
            title: 'Что не так?',
            description:
                'Напишите, что поправить. Блюдо пересчитается по тому же фото.',
          ),
          TextField(
            controller: _text,
            autofocus: true,
            enabled: !_sending,
            minLines: 3,
            maxLines: 8,
            maxLength: _maxLength,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 17),
            decoration: InputDecoration(
              hintText: 'Например: это индейка, а не курица, и риса меньше',
              hintStyle: TextStyle(color: c.mutedForeground),
              filled: true,
              fillColor: c.base,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(18),
            ),
          ),
        ],
      ),
      footer: PrimaryButton(
        label: _sending ? 'Отправляем…' : 'Исправить',
        loading: _sending,
        onPressed: _text.text.trim().isEmpty ? null : () => unawaited(_send()),
      ),
    );
  }
}
