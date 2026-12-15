import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../core/convex/convex_providers.dart';
import '../../shared/widgets/app_screen.dart';
import '../observers/data/observer_providers.dart';
import 'monthly_report_pdf.dart';

/// Собирает отчёт за 30 дней и открывает системное «Поделиться».
Future<void> exportMonthlyReport(BuildContext context, WidgetRef ref) async {
  showToast(context, 'Собираю отчёт…');
  try {
    final report = await ref.read(convexClientProvider).query(
      'reports/getMonthlyReport:default',
      {'timezoneOffsetMinutes': jsTimezoneOffset()},
    );
    // Шрифты с кириллицей; скачиваются один раз и кешируются.
    final bytes = await buildMonthlyReportPdf(
      report as Map,
      regular: await PdfGoogleFonts.robotoRegular(),
      bold: await PdfGoogleFonts.robotoBold(),
    );
    await Printing.sharePdf(bytes: bytes, filename: 'teren-report.pdf');
  } catch (e) {
    debugPrint('exportMonthlyReport: $e');
    if (context.mounted) {
      showToast(
        context,
        'Не удалось собрать отчёт. Попробуйте ещё раз',
        error: true,
      );
    }
  }
}
