import 'dart:io';

import 'package:app_settings/app_settings.dart';
import 'package:health/health.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/glucose.dart';
import '../domain/health_sync.dart';

/// Доступность данных здоровья на устройстве.
enum HealthAvailability { available, needsInstall, unsupported }

enum HealthConnectResult { granted, denied, needsInstall, unsupported }

/// Обёртка над Apple Health (iOS) и Health Connect (Android).
/// Только чтение: шаги, активная энергия, дистанция и, по желанию, глюкоза.
class HealthPlatform {
  HealthPlatform([Health? health]) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  static bool get isSupported => Platform.isIOS || Platform.isAndroid;

  /// «Apple Health» или «Health Connect».
  static String get name => Platform.isIOS ? 'Apple Health' : 'Health Connect';

  /// Значение `source` для бэкенда.
  static String get source => Platform.isIOS ? 'healthkit' : 'healthconnect';

  static const _connectedKey = 'health_connected_v1';
  static const _promptSeenKey = 'health_prompt_seen_v1';
  static String _glucoseSyncKey(String userId) =>
      'health_glucose_last_sync_$userId';

  static final _distance = Platform.isIOS
      ? HealthDataType.DISTANCE_WALKING_RUNNING
      : HealthDataType.DISTANCE_DELTA;

  static List<HealthDataType> _types({required bool glucose}) => [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    _distance,
    if (glucose) HealthDataType.BLOOD_GLUCOSE,
  ];

  Future<void> _configure() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  Future<HealthAvailability> availability() async {
    if (!isSupported) return HealthAvailability.unsupported;
    if (Platform.isIOS) return HealthAvailability.available;
    await _configure();
    return switch (await _health.getHealthConnectSdkStatus()) {
      HealthConnectSdkStatus.sdkAvailable => HealthAvailability.available,
      HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired =>
        HealthAvailability.needsInstall,
      _ => HealthAvailability.unsupported,
    };
  }

  /// Подключено ли. iOS не говорит, выдан ли доступ на чтение,
  /// поэтому запоминаем, что человек прошёл запрос.
  Future<bool> isConnected() async {
    if (!isSupported) return false;
    final prefs = await SharedPreferences.getInstance();
    if (Platform.isIOS) return prefs.getBool(_connectedKey) ?? false;
    if (await availability() != HealthAvailability.available) return false;
    return await _health.hasPermissions([HealthDataType.STEPS]) ?? false;
  }

  Future<HealthConnectResult> connect({required bool glucose}) async {
    switch (await availability()) {
      case HealthAvailability.unsupported:
        return HealthConnectResult.unsupported;
      case HealthAvailability.needsInstall:
        return HealthConnectResult.needsInstall;
      case HealthAvailability.available:
        break;
    }
    await _configure();
    final granted = await _health.requestAuthorization(
      _types(glucose: glucose),
    );
    if (granted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_connectedKey, true);
    }
    return granted ? HealthConnectResult.granted : HealthConnectResult.denied;
  }

  Future<void> installProvider() async {
    await _configure();
    await _health.installHealthConnect();
  }

  /// iOS — настройки приложения; Android — экран Health Connect.
  Future<void> openPermissionSettings() => AppSettings.openAppSettings();

  /// Шаги, ккал и метры по дням за последние [days] суток, считая сегодня.
  Future<List<MovementDay>> fetchMovement(int days) async {
    await _configure();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - (days - 1));
    final points = await _health.getHealthIntervalDataFromTypes(
      startDate: start,
      endDate: now,
      types: _types(glucose: false),
      interval: const Duration(days: 1).inSeconds,
    );
    return mergeMovement([
      for (final p in points)
        if (p.value case NumericHealthValue(:final numericValue))
          (
            date: p.dateFrom,
            kind: switch (p.type) {
              HealthDataType.STEPS => MovementKind.steps,
              HealthDataType.ACTIVE_ENERGY_BURNED => MovementKind.energy,
              _ => MovementKind.distance,
            },
            value: numericValue.toDouble(),
          ),
    ]);
  }

  /// Показания глюкозы начиная с [since], в единице [unit].
  /// Плагин отдаёт мг/дл, переводим сами.
  Future<List<HealthGlucoseSample>> fetchGlucose(
    DateTime since,
    GlucoseUnit unit,
  ) async {
    await _configure();
    final points = await _health.getHealthDataFromTypes(
      types: const [HealthDataType.BLOOD_GLUCOSE],
      startTime: since,
      endTime: DateTime.now(),
    );
    return [
      for (final p in points)
        if (p.value case NumericHealthValue(:final numericValue))
          HealthGlucoseSample(
            value: roundGlucose(
              fromMmol(numericValue.toDouble() / mgPerMmol, unit),
              unit,
            ),
            unit: unit,
            recordedAt: p.dateFrom,
            // Префикс не даёт id Health Connect совпасть с UUID HealthKit.
            externalId: Platform.isIOS ? p.uuid : 'hc:${p.uuid}',
          ),
    ];
  }

  static Future<DateTime?> lastGlucoseSync(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_glucoseSyncKey(userId));
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  static Future<void> setLastGlucoseSync(String userId, DateTime at) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_glucoseSyncKey(userId), at.millisecondsSinceEpoch);
  }

  static Future<bool> promptSeen() async =>
      (await SharedPreferences.getInstance()).getBool(_promptSeenKey) ?? false;

  static Future<void> markPromptSeen() async =>
      (await SharedPreferences.getInstance()).setBool(_promptSeenKey, true);
}
