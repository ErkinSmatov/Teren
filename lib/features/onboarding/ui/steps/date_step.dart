import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Дата рождения: барабан дня, месяца, года и возраст крупно.
class DateStep extends StatelessWidget {
  const DateStep({super.key, required this.value, required this.onChanged});

  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  static int ageOf(DateTime birth) {
    final now = DateTime.now();
    var age = now.year - birth.year;
    if (now.month < birth.month ||
        (now.month == birth.month && now.day < birth.day)) {
      age--;
    }
    return age;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    return Column(
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${ageOf(value)}',
                style: AppTheme.numeric(size: 56),
              ),
              TextSpan(
                text: ' лет',
                style: TextStyle(fontSize: 20, color: c.mutedForeground),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          child: CupertinoTheme(
            data: CupertinoThemeData(
              textTheme: CupertinoTextThemeData(
                dateTimePickerTextStyle: TextStyle(
                  fontSize: 20,
                  color: c.foreground,
                ),
              ),
            ),
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.date,
              initialDateTime: value,
              minimumDate: DateTime(now.year - 100),
              maximumDate: DateTime(now.year - 12, now.month, now.day),
              dateOrder: DatePickerDateOrder.dmy,
              onDateTimeChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
