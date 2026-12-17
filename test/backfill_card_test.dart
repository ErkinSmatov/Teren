import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teren/core/theme/app_theme.dart';
import 'package:teren/features/meal/domain/backfill.dart';
import 'package:teren/features/meal/ui/widgets/backfill_time_card.dart';

void main() {
  testWidgets('карточка времени при записи задним числом', (tester) async {
    MealSlot? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: BackfillTimeCard(
            day: DateTime(2026, 12, 15),
            slot: MealSlot.dinner,
            time: const TimeOfDay(hour: 20, minute: 0),
            onSlot: (s) => picked = s,
            onTime: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Запись за 15 декабря'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
    await tester.tap(find.text('Обед'));
    await tester.pumpAndSettle();
    expect(picked, MealSlot.lunch);
  });
}
