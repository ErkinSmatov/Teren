import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../meal/ui/confirm_meal_screen.dart';

/// Лимит описания совпадает с проверкой на бэкенде.
const _maxLength = 500;

/// «Описать блюдо»: текст уходит ИИ на экране проверки.
class DescribeScreen extends StatefulWidget {
  const DescribeScreen({super.key});

  @override
  State<DescribeScreen> createState() => _DescribeScreenState();
}

class _DescribeScreenState extends State<DescribeScreen> {
  final _text = TextEditingController();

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

  void _analyze() {
    final description = _text.text.trim();
    if (description.isEmpty) return;
    context.pushReplacement(
      Routes.confirmMeal,
      extra: ConfirmMealSource.description(description),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScreen(
      title: 'Описать блюдо',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenTitle(
            title: 'Что вы съели?',
            description: 'Опишите блюдо и его ингредиенты',
          ),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 3,
            maxLines: 8,
            maxLength: _maxLength,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 17),
            decoration: InputDecoration(
              hintText: 'Например: два тоста с авокадо и яйцо-глазунья',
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
        label: 'Анализировать блюдо',
        onPressed: _text.text.trim().isEmpty ? null : _analyze,
      ),
    );
  }
}
