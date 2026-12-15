import '../../health/domain/blood_pressure.dart';
import '../../health/domain/glucose.dart';
import '../../health/domain/health_sync.dart';
import '../../home/domain/meal.dart';

DateTime _ms(Object? v) =>
    DateTime.fromMillisecondsSinceEpoch((v as num).toInt());

int? _int(Object? v) => (v as num?)?.round();

/// Клиника врача, если наблюдатель — врач.
String? _clinic(Object? doctor) =>
    doctor is Map ? doctor['clinic'] as String? : null;

/// Тот, кто наблюдает за мной.
class Observer {
  Observer.fromJson(Map j)
    : linkId = j['linkId'] as String,
      displayName = j['displayName'] as String,
      linkedAt = _ms(j['linkedAt']),
      doctorClinic = _clinic(j['doctor']);

  final String linkId;
  final String displayName;
  final DateTime linkedAt;
  final String? doctorClinic;
}

/// Запрос «хочу наблюдать за вами».
class ObservationRequest {
  ObservationRequest.fromJson(Map j)
    : linkId = j['linkId'] as String,
      displayName = j['displayName'] as String,
      requestedAt = _ms(j['requestedAt']),
      doctorClinic = _clinic(j['doctor']);

  final String linkId;
  final String displayName;
  final DateTime requestedAt;
  final String? doctorClinic;
}

/// Тот, за кем наблюдаю я: либо ждёт подтверждения, либо активен.
sealed class ObservedItem {
  const ObservedItem(this.linkId);

  final String linkId;

  static ObservedItem fromJson(Map j) => j['status'] == 'pending'
      ? PendingObserved(j['linkId'] as String, _ms(j['requestedAt']))
      : ObservedPatient.fromJson(j);
}

class PendingObserved extends ObservedItem {
  const PendingObserved(super.linkId, this.requestedAt);

  final DateTime requestedAt;
}

class ObservedPatient extends ObservedItem {
  ObservedPatient.fromJson(Map j)
    : patientId = j['patientId'] as String,
      displayName = j['displayName'] as String,
      caloriesTotal = _int(j['caloriesTotal']) ?? 0,
      isCaloriesExceeded = j['isCaloriesExceeded'] == true,
      latestGlucose = j['latestGlucose'] is Map
          ? GlucoseReading.fromJson(j['latestGlucose'] as Map)
          : null,
      isGlucoseOutOfRange = j['isGlucoseOutOfRange'] == true,
      steps = _int(j['steps']),
      distanceMeters = (j['distanceMeters'] as num?)?.toDouble(),
      super(j['linkId'] as String);

  final String patientId;
  final String displayName;
  final int caloriesTotal;
  final bool isCaloriesExceeded;
  final GlucoseReading? latestGlucose;
  final bool isGlucoseOutOfRange;
  final int? steps;
  final double? distanceMeters;
}

/// Результат ввода кода наблюдения.
enum RedeemOutcome { active, pending, notFound, self, rejected }

RedeemOutcome redeemOutcome(Object? result) {
  if (result is! Map) return RedeemOutcome.rejected;
  if (result['ok'] == true) {
    return result['status'] == 'pending'
        ? RedeemOutcome.pending
        : RedeemOutcome.active;
  }
  return switch (result['error']) {
    'CODE_NOT_FOUND' => RedeemOutcome.notFound,
    'CANNOT_OBSERVE_SELF' => RedeemOutcome.self,
    // Причину отказа не называем.
    _ => RedeemOutcome.rejected,
  };
}

/// Сегодняшние данные наблюдаемого.
class PatientToday {
  PatientToday.fromJson(Map j)
    : displayName = j['displayName'] as String,
      streak = _int(j['streak']) ?? 0,
      meals = [for (final m in j['meals'] as List) Meal.fromJson(m as Map)],
      movement = j['movement'] is Map
          ? MovementDay.fromJson(j['movement'] as Map)
          : null,
      glucose = [
        for (final r in j['glucoseReadings'] as List? ?? const [])
          GlucoseReading.fromJson(r as Map),
      ],
      bloodPressure = [
        for (final r in j['bloodPressureReadings'] as List? ?? const [])
          BloodPressureReading.fromJson(r as Map),
      ],
      targets = j['targets'] is Map
          ? (j['targets'] as Map).cast<String, dynamic>()
          : null,
      isGlucometerTrack = j['isGlucometerTrack'] == true;

  final String displayName;
  final int streak;
  final List<Meal> meals;
  final MovementDay? movement;
  final List<GlucoseReading> glucose;
  final List<BloodPressureReading> bloodPressure;
  final Map<String, dynamic>? targets;
  final bool isGlucometerTrack;
}

/// Один день истории наблюдаемого (последние 30 дней).
class PatientHistoryDay {
  PatientHistoryDay.fromJson(Map j)
    : date = j['date'] as String,
      calories = _int(j['calories']) ?? 0,
      steps = _int(j['steps']),
      distanceMeters = (j['distanceMeters'] as num?)?.toDouble(),
      glucose = j['glucose'] is Map
          ? DayGlucose.fromJson(j['glucose'] as Map)
          : null;

  final String date;
  final int calories;
  final int? steps;
  final double? distanceMeters;
  final DayGlucose? glucose;
}

class DayGlucose {
  DayGlucose.fromJson(Map j)
    : average = j['average'] as num,
      min = j['min'] as num,
      max = j['max'] as num,
      unit = GlucoseUnit.fromApi(j['unit']);

  final num average;
  final num min;
  final num max;
  final GlucoseUnit unit;
}
