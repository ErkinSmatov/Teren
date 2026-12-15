import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../profile/data/profile_providers.dart';
import '../domain/glucose.dart';
import '../domain/health_sync.dart';
import 'health_platform.dart';
import 'health_providers.dart';

final healthPlatformProvider = Provider<HealthPlatform>(
  (_) => HealthPlatform(),
);

/// Забирает активность и глюкозу из Apple Health / Health Connect
/// и отправляет на сервер. Не чаще раза в 5 минут на канал, без
/// параллельных запусков: иначе каждое сворачивание приложения
/// давало бы лишние запросы к серверу.
class HealthSync {
  HealthSync(this._ref);

  final Ref _ref;

  static const throttle = Duration(minutes: 5);

  DateTime? _lastMovement;
  DateTime? _lastGlucose;
  bool _running = false;

  HealthPlatform get _platform => _ref.read(healthPlatformProvider);

  /// [force] — по кнопке «Обновить данные», без учёта паузы.
  Future<void> run({bool force = false}) async {
    if (_running || !HealthPlatform.isSupported) return;
    _running = true;
    try {
      if (!await _platform.isConnected()) return;
      final now = DateTime.now();
      bool due(DateTime? last) =>
          force || last == null || now.difference(last) >= throttle;

      if (due(_lastMovement)) {
        _lastMovement = now;
        final days = await _platform.fetchMovement(movementSyncDays);
        if (days.isNotEmpty) {
          await _ref.read(healthApiProvider).syncMovement(days);
        }
      }

      final profile = _ref.read(profileProvider).value;
      final userId = profile?['userId'] as String?;
      if (userId != null &&
          _ref.read(hasHealthBlocksProvider) &&
          due(_lastGlucose)) {
        _lastGlucose = now;
        await _syncGlucose(userId, now);
      }
    } catch (e, s) {
      // Сбой синхронизации не мешает работе: попробуем в следующий раз.
      debugPrint('Health sync failed: $e\n$s');
    } finally {
      _running = false;
    }
  }

  Future<void> _syncGlucose(String userId, DateTime startedAt) async {
    final since = glucoseSince(
      await HealthPlatform.lastGlucoseSync(userId),
      startedAt,
    );
    // Единица — как в ручных показаниях человека, иначе ммоль/л.
    final unit =
        await _ref.read(healthApiProvider).lastManualGlucoseUnit() ??
        GlucoseUnit.mmol;
    final samples = await _platform.fetchGlucose(since, unit);
    final api = _ref.read(healthApiProvider);
    // Пачки по очереди, чтобы не давать пик нагрузки на сервер.
    for (final batch in glucoseBatches(samples)) {
      await api.importGlucose(HealthPlatform.source, batch);
    }
    // Отметку ставим только когда отправлены все пачки.
    await HealthPlatform.setLastGlucoseSync(userId, startedAt);
  }
}

final healthSyncProvider = Provider<HealthSync>(HealthSync.new);
