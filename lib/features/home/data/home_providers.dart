import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_providers.dart';
import '../../onboarding/domain/onboarding_data.dart';
import '../../profile/data/profile_providers.dart';
import '../domain/meal.dart';

/// Границы текущей недели (пн–вс) в локальном времени.
class WeekBounds {
  WeekBounds(DateTime now)
    : monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));

  final DateTime monday;

  /// Начала 8 суток (7 дней + конец недели) в мс — формат бэкенда.
  List<int> get dayStartsMs => [
    for (var i = 0; i <= 7; i++)
      DateTime(
        monday.year,
        monday.month,
        monday.day + i,
      ).millisecondsSinceEpoch,
  ];

  DateTime day(int i) => DateTime(monday.year, monday.month, monday.day + i);
}

final weekBoundsProvider = Provider<WeekBounds>(
  (ref) => WeekBounds(DateTime.now()),
);

/// Индекс сегодняшнего дня недели: 0 = понедельник.
int todayIndex() => DateTime.now().weekday - 1;

/// Выбранный день на главной.
final selectedDayProvider = NotifierProvider<SelectedDay, int>(SelectedDay.new);

class SelectedDay extends Notifier<int> {
  @override
  int build() => todayIndex();

  void select(int day) => state = day;
}

/// Приёмы пищи за неделю: 7 списков, новые сверху.
final weekMealsProvider = Provider<AsyncValue<List<List<Meal>>>>((ref) {
  final week = ref.watch(weekBoundsProvider);
  final raw = ref.watch(
    convexQueryProvider(
      ConvexQuery('meals/getWeekMeals:default', {
        'dayStartsUtc': week.dayStartsMs,
      }),
    ),
  );
  return raw.whenData(
    (value) => [
      for (final day in (value as List? ?? const []))
        [for (final m in day as List) Meal.fromJson(m as Map)],
    ],
  );
});

/// Цели на день из профиля; до загрузки — значения по умолчанию.
final targetsProvider = Provider<NutritionTargets>((ref) {
  final t = ref.watch(profileProvider).value?['targets'];
  return t is Map
      ? NutritionTargets.fromJson(t.cast<String, dynamic>())
      : NutritionTargets.fallback;
});

/// Серия дней подряд с едой.
final streakProvider = Provider<int>((ref) {
  final v = ref
      .watch(
        convexQueryProvider(
          ConvexQuery('home/getStreak:default', {
            // Как Date.getTimezoneOffset() в JS: минуты до UTC, к западу > 0.
            'timezoneOffsetMinutes': -DateTime.now().timeZoneOffset.inMinutes,
          }),
        ),
      )
      .value;
  return v is num ? v.toInt() : 0;
});

/// Имя для приветствия.
final userNameProvider = Provider<String?>((ref) {
  final v = ref
      .watch(
        convexQueryProvider(ConvexQuery('home/getCurrentUserName:default')),
      )
      .value;
  return v is String ? v : null;
});

/// Сколько новых запросов на наблюдение.
final incomingRequestsCountProvider = Provider<int>((ref) {
  final v = ref
      .watch(
        convexQueryProvider(
          ConvexQuery('observers/getIncomingRequests:default'),
        ),
      )
      .value;
  return v is List ? v.length : 0;
});
