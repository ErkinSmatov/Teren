import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:teren/features/reports/monthly_report_pdf.dart';

void main() {
  test('отчёт собирается в PDF', () async {
    final day = {
      'date': '2026-12-15',
      'calories': 1800.4,
      'protein': 90.0,
      'carbs': 200.0,
      'fat': 60.0,
      'fiber': 25.0,
      'mealsCount': 3.0,
      'steps': 6420.0,
      'glucoseAvgMmolL': 6.2,
      'glucoseOutOfRangeCount': 1.0,
      'bpSystolicAvg': 125.0,
      'bpDiastolicAvg': 80.0,
    };
    // Шрифт из системы, чтобы тест не ходил в сеть.
    final font = pw.Font.ttf(
      File(
        '/System/Library/Fonts/Supplemental/Arial.ttf',
      ).readAsBytesSync().buffer.asByteData(),
    );
    final bytes = await buildMonthlyReportPdf(
      {
        'totalDays': 30,
        'loggedDaysCount': 1,
        'goalTrack': 'glucometer',
        'targets': {'calories': 2000},
        'days': [
          day,
          {...day, 'date': '2026-12-16', 'mealsCount': 0},
        ],
        'nutrientTotals': {
          'vitamins': {'a': 900, 'c': 80},
          'minerals': {'iron': 12},
        },
        'glucose': {'readingsCount': 4, 'inRangeCount': 3},
        'bloodPressure': {
          'avgSystolic': 125,
          'avgDiastolic': 80,
          'avgPulse': 70,
        },
      },
      regular: font,
      bold: font,
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  }, skip: !File('/System/Library/Fonts/Supplemental/Arial.ttf').existsSync());
}
