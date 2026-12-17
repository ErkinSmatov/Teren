import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../data/meal_api.dart';
import '../domain/backfill.dart';

/// Ищет продукт по штрихкоду, создаёт блюдо и открывает его карточку.
class BarcodeMealScreen extends ConsumerStatefulWidget {
  const BarcodeMealScreen({super.key, required this.barcode});

  final String barcode;

  @override
  ConsumerState<BarcodeMealScreen> createState() => _BarcodeMealScreenState();
}

class _BarcodeMealScreenState extends ConsumerState<BarcodeMealScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final id = await ref
          .read(mealApiProvider)
          .createFromBarcode(
            widget.barcode,
            eatenAt: switch (ref.read(addMealPastDayProvider)) {
              final day? => defaultBarcodeEatenAt(day, DateTime.now()),
              null => null,
            },
          );
      if (mounted) context.pushReplacement(Routes.meal(id));
    } catch (e) {
      if (!mounted) return;
      showToast(
        context,
        e is MealApiException ? e.message : 'Ошибка при анализе блюда',
        error: true,
      );
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScreen(
      title: 'Штрихкод',
      scrollable: false,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            CircularProgressIndicator(color: c.foreground),
            Text(
              'Ищем продукт ${widget.barcode}…',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: c.mutedForeground),
            ),
          ],
        ),
      ),
    );
  }
}
