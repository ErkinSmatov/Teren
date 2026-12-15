import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/observer_providers.dart';

/// Пишет в журнал доступа пациента, пока экран открыт:
/// сразу и затем каждые 15 минут.
class AccessLogger extends ConsumerStatefulWidget {
  const AccessLogger({
    super.key,
    required this.patientId,
    required this.sections,
    required this.child,
  });

  final String patientId;
  final List<String> sections;
  final Widget child;

  @override
  ConsumerState<AccessLogger> createState() => _AccessLoggerState();
}

class _AccessLoggerState extends ConsumerState<AccessLogger> {
  Timer? _timer;

  void _log() => ref
      .read(observerApiProvider)
      .logAccess(widget.patientId, widget.sections)
      .catchError((Object e) => debugPrint('logAccess: $e'));

  @override
  void initState() {
    super.initState();
    _log();
    _timer = Timer.periodic(const Duration(minutes: 15), (_) => _log());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
