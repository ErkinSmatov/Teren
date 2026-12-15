/// Показание тонометра.
class BloodPressureReading {
  const BloodPressureReading({
    required this.id,
    required this.systolic,
    required this.diastolic,
    required this.recordedAt,
    this.pulse,
  });

  final String id;
  final int systolic;
  final int diastolic;
  final int? pulse;
  final DateTime recordedAt;

  factory BloodPressureReading.fromJson(Map json) => BloodPressureReading(
    id: json['_id'] as String,
    systolic: (json['systolic'] as num).round(),
    diastolic: (json['diastolic'] as num).round(),
    pulse: (json['pulse'] as num?)?.round(),
    // У старых записей нет recordedAt: берём время создания.
    recordedAt: DateTime.fromMillisecondsSinceEpoch(
      ((json['recordedAt'] ?? json['_creationTime']) as num).round(),
    ),
  );
}

/// Ошибка ввода для человека; null — всё в порядке.
/// Диапазоны совпадают с проверкой на бэкенде.
String? bloodPressureError(int systolic, int diastolic, int? pulse) {
  bool inRange(int v, int min, int max) => v >= min && v <= max;
  if (!inRange(systolic, 50, 300)) {
    return 'Верхнее давление должно быть от 50 до 300';
  }
  if (!inRange(diastolic, 30, 200)) {
    return 'Нижнее давление должно быть от 30 до 200';
  }
  if (systolic <= diastolic) {
    return 'Верхнее давление должно быть больше нижнего';
  }
  if (pulse != null && !inRange(pulse, 20, 250)) {
    return 'Пульс должен быть от 20 до 250';
  }
  return null;
}
