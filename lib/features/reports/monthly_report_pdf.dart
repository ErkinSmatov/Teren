import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Отчёт за последние 30 дней для врача: сводка, таблица по дням,
/// витамины и минералы. Вход — ответ reports/getMonthlyReport.
Future<Uint8List> buildMonthlyReportPdf(
  Map report, {
  required pw.Font regular,
  required pw.Font bold,
  DateTime? now,
}) {
  final days = [for (final d in report['days'] as List) d as Map];
  final targets = report['targets'] as Map;
  final glucose = report['glucose'] as Map?;
  final pressure = report['bloodPressure'] as Map?;
  final nutrients = report['nutrientTotals'] as Map?;
  final logged = (report['loggedDaysCount'] as num).toInt();
  final total = (report['totalDays'] as num).toInt();

  num n(Map m, String k) => (m[k] as num?) ?? 0;
  final withMeals = days.where((d) => n(d, 'mealsCount') > 0).toList();
  double? avg(String k) => withMeals.isEmpty
      ? null
      : withMeals.fold<num>(0, (s, d) => s + n(d, k)) / withMeals.length;
  final overTarget = withMeals
      .where((d) => n(d, 'calories') > n(targets, 'calories'))
      .length;
  final track = switch (report['goalTrack']) {
    'biohacking' => 'Биохакинг',
    'glucometer' => 'Диабет',
    'weightControl' => 'Контроль веса',
    final String other => other,
    _ => null,
  };

  const grey = PdfColor.fromInt(0xFF666666);
  const line = PdfColor.fromInt(0xFFE2E2E2);
  const warn = PdfColor.fromInt(0xFFC0392B);
  final small = pw.TextStyle(fontSize: 10, color: grey);

  pw.Widget card(String title, String value, String hint) => pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: line),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: small),
          pw.SizedBox(height: 4),
          pw.Text(value, style: pw.TextStyle(font: bold, fontSize: 16)),
          pw.SizedBox(height: 2),
          pw.Text(hint, style: small.copyWith(fontSize: 8)),
        ],
      ),
    ),
  );

  final cards = [
    card(
      'Дней с записями',
      '$logged/$total',
      '$overTarget дн. выше цели по калориям',
    ),
    card(
      'Ср. калории',
      _r(avg('calories')),
      'цель ${n(targets, 'calories').round()} ккал',
    ),
    card(
      'Ср. БЖУ',
      '${_r(avg('protein'))}/${_r(avg('carbs'))}/${_r(avg('fat'))}',
      'белки/углеводы/жиры, г',
    ),
    if (glucose != null)
      card(
        'Глюкоза',
        _percent(n(glucose, 'inRangeCount'), n(glucose, 'readingsCount')),
        'измерений в норме (${n(glucose, 'readingsCount')} всего)',
      ),
    if (pressure != null)
      card(
        'Давление',
        '${_r(pressure['avgSystolic'] as num?)}/${_r(pressure['avgDiastolic'] as num?)}',
        'в среднем, пульс ${_r(pressure['avgPulse'] as num?)}',
      ),
  ];

  final headers = [
    'Дата',
    'Ккал',
    'Белки',
    'Угл.',
    'Жиры',
    'Клетч.',
    if (glucose != null) 'Глюкоза',
    if (pressure != null) 'Давление',
    'Шаги',
  ];
  final rows = [
    for (final d in days)
      [
        _ddmm(d['date'] as String),
        for (final k in ['calories', 'protein', 'carbs', 'fat', 'fiber'])
          n(d, 'mealsCount') > 0 ? _r(n(d, k)) : '—',
        if (glucose != null)
          d['glucoseAvgMmolL'] == null
              ? '—'
              : '${_r(d['glucoseAvgMmolL'] as num, 1).replaceAll('.', ',')} ммоль/л'
                    '${n(d, 'glucoseOutOfRangeCount') > 0 ? ' (${n(d, 'glucoseOutOfRangeCount')} вне нормы)' : ''}',
        if (pressure != null)
          d['bpSystolicAvg'] == null
              ? '—'
              : '${_r(d['bpSystolicAvg'] as num)}/${_r(d['bpDiastolicAvg'] as num?)}',
        d['steps'] == null ? '—' : _thousands((d['steps'] as num).round()),
      ],
  ];

  final perDay = logged < 1 ? 1 : logged;
  List<String> nutrientRow(
    String label,
    String group,
    String key,
    String unit,
  ) {
    final v = ((nutrients?[group] as Map?)?[key] as num?) ?? 0;
    return [label, '${_r(v, 1)} $unit', '${_r(v / perDay, 1)} $unit'];
  }

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Отчёт о питании и здоровье',
  );
  final generated = now ?? DateTime.now();

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Text(
          'Отчёт о питании и здоровье',
          style: pw.TextStyle(font: bold, fontSize: 20),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Период: ${_ddmm(days.first['date'] as String)}–'
          '${_ddmm(days.last['date'] as String)}'
          '${track == null ? '' : ' · Режим: $track'}',
          style: small,
        ),
        pw.SizedBox(height: 16),
        // По три карточки в ряд.
        for (var i = 0; i < cards.length; i += 3)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Row(
              children: [
                for (final (j, c) in cards.skip(i).take(3).indexed) ...[
                  if (j > 0) pw.SizedBox(width: 8),
                  c,
                ],
              ],
            ),
          ),
        pw.SizedBox(height: 16),
        pw.Text('По дням', style: pw.TextStyle(font: bold, fontSize: 14)),
        pw.SizedBox(height: 8),
        _table(headers, rows, bold, warnColor: warn),
        if (nutrients != null) ...[
          pw.SizedBox(height: 20),
          pw.Text(
            'Витамины и минералы',
            style: pw.TextStyle(font: bold, fontSize: 14),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Сумма за период и среднее за день с записями ($logged дн.)',
            style: small,
          ),
          pw.SizedBox(height: 8),
          _table(
            ['Нутриент', 'Всего за месяц', 'В среднем за день'],
            [
              nutrientRow('Витамин A', 'vitamins', 'a', 'мкг'),
              nutrientRow('Витамин B12', 'vitamins', 'b12', 'мкг'),
              nutrientRow('Витамин B9 (фолиевая)', 'vitamins', 'b9', 'мкг'),
              nutrientRow('Витамин C', 'vitamins', 'c', 'мг'),
              nutrientRow('Витамин D', 'vitamins', 'd', 'мкг'),
              nutrientRow('Витамин E', 'vitamins', 'e', 'мг'),
              nutrientRow('Витамин K', 'vitamins', 'k', 'мкг'),
              nutrientRow('Калий', 'minerals', 'potassium', 'мг'),
              nutrientRow('Магний', 'minerals', 'magnesium', 'мг'),
              nutrientRow('Кальций', 'minerals', 'calcium', 'мг'),
              nutrientRow('Железо', 'minerals', 'iron', 'мг'),
              nutrientRow('Цинк', 'minerals', 'zinc', 'мг'),
            ],
            bold,
          ),
        ],
        pw.SizedBox(height: 20),
        pw.Text(
          'Сформировано в Teren ${_ddmm(_iso(generated))}.${generated.year}. '
          'Данные носят информационный характер и не являются медицинской '
          'рекомендацией.',
          style: small.copyWith(fontSize: 8),
        ),
      ],
    ),
  );
  return doc.save();
}

pw.Widget _table(
  List<String> headers,
  List<List<String>> rows,
  pw.Font bold, {
  PdfColor? warnColor,
}) => pw.TableHelper.fromTextArray(
  headers: headers,
  data: rows,
  border: const pw.TableBorder(
    horizontalInside: pw.BorderSide(color: PdfColor.fromInt(0xFFEEEEEE)),
    bottom: pw.BorderSide(color: PdfColor.fromInt(0xFFEEEEEE)),
  ),
  headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF7F7F7)),
  headerStyle: pw.TextStyle(
    font: bold,
    fontSize: 9,
    color: const PdfColor.fromInt(0xFF666666),
  ),
  cellStyle: const pw.TextStyle(fontSize: 9),
  cellAlignment: pw.Alignment.centerLeft,
  headerAlignment: pw.Alignment.centerLeft,
  cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
);

String _r(num? v, [int digits = 0]) =>
    v == null ? '—' : v.toStringAsFixed(digits);

String _percent(num part, num total) =>
    total == 0 ? '—' : '${(part / total * 100).round()}%';

/// «2026-12-15» → «15.12».
String _ddmm(String date) {
  final p = date.split('-');
  return '${p[2]}.${p[1]}';
}

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _thousands(int v) =>
    v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');
