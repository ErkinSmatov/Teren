import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../health/domain/health_sync.dart';
import '../../home/data/home_providers.dart';
import '../data/history_providers.dart';

const _months = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];
const _weekdays = ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс'];

/// «Серия»: сколько дней подряд записана еда и календарь месяца,
/// где точкой отмечены дни с записями. Тап по дню — история дня.
class StreakScreen extends ConsumerStatefulWidget {
  const StreakScreen({super.key});

  @override
  ConsumerState<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends ConsumerState<StreakScreen> {
  DateTime _month = MonthBounds(DateTime.now()).first;

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final streak = ref.watch(streakProvider);
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;

    return AppScreen(
      title: 'Серия',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            child: streak == 0
                ? Column(
                    spacing: 4,
                    children: [
                      const Text(
                        'Серия ещё не началась',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Запишите приём пищи сегодня, чтобы начать отсчёт',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: c.mutedForeground,
                        ),
                      ),
                    ],
                  )
                : Column(
                    spacing: 4,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 36,
                        color: c.orange,
                      ),
                      Text(
                        '$streak',
                        style: AppTheme.numeric(
                          size: 40,
                        ).copyWith(color: c.orange),
                      ),
                      Text(
                        'дней подряд',
                        style: TextStyle(
                          fontSize: 14,
                          color: c.mutedForeground,
                        ),
                      ),
                    ],
                  ),
          ),
          SurfaceCard(
            child: Column(
              spacing: 12,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Предыдущий месяц',
                      onPressed: () => _shift(-1),
                      icon: Icon(LucideIcons.chevronLeft, color: c.foreground),
                    ),
                    Expanded(
                      child: Text(
                        '${_months[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Следующий месяц',
                      // В будущее листать незачем.
                      onPressed: isCurrent ? null : () => _shift(1),
                      icon: Icon(
                        LucideIcons.chevronRight,
                        color: isCurrent
                            ? c.mutedForeground.withValues(alpha: 0.3)
                            : c.foreground,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  // Свайп по календарю листает месяцы.
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v > 200) _shift(-1);
                    if (v < -200 && !isCurrent) _shift(1);
                  },
                  child: _MonthGrid(month: _month),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthGrid extends ConsumerWidget {
  const _MonthGrid({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final bounds = MonthBounds(month);
    final meals = ref.watch(monthMealsProvider(month)).value;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Пустые клетки до 1-го числа: неделя начинается с понедельника.
    final lead = bounds.first.weekday - 1;
    final cells = lead + bounds.length;

    return Column(
      spacing: 4,
      children: [
        Row(
          children: [
            for (final w in _weekdays)
              Expanded(
                child: Text(
                  w,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ),
          ],
        ),
        for (var row = 0; row * 7 < cells; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final i = row * 7 + col - lead;
                      if (i < 0 || i >= bounds.length) {
                        return const SizedBox(height: 44);
                      }
                      final day = bounds.day(i);
                      final future = day.isAfter(today);
                      final isToday = day == today;
                      final logged = meals?[i].isNotEmpty ?? false;
                      return _DayCell(
                        day: day.day,
                        isToday: isToday,
                        disabled: future,
                        logged: logged,
                        onTap: future
                            ? null
                            : () =>
                                  context.push(Routes.historyDay(dateKey(day))),
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.disabled,
    required this.logged,
    required this.onTap,
  });

  final int day;
  final bool isToday;
  final bool disabled;
  final bool logged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = disabled
        ? c.mutedForeground.withValues(alpha: 0.4)
        : isToday
        ? c.accentText
        : c.foreground;
    return Semantics(
      button: onTap != null,
      label: '$day${logged ? ', есть записи' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 44,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 3,
            children: [
              Text(
                '$day',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                  color: color,
                ),
              ),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: logged
                      ? c.mutedForeground.withValues(alpha: 0.4)
                      : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
