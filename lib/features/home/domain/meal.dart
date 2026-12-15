import '../../meal/domain/nutrients.dart';

/// Приём пищи из Convex (`meals`), только поля, нужные клиенту.
class Macros {
  const Macros({
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  static const zero = Macros();

  factory Macros.fromJson(Object? json) {
    if (json is! Map) return zero;
    return Macros(
      calories: _num(json['calories']),
      protein: _num(json['protein']),
      carbs: _num(json['carbs']),
      fat: _num(json['fat']),
    );
  }

  Macros operator +(Macros o) => Macros(
    calories: calories + o.calories,
    protein: protein + o.protein,
    carbs: carbs + o.carbs,
    fat: fat + o.fat,
  );

  /// Калорийность по БЖУ: 4 ккал/г белка и углеводов, 9 ккал/г жира.
  double get kcalFromMacros => protein * 4 + carbs * 4 + fat * 9;
}

class Micros {
  const Micros({
    this.score = 0,
    this.fiber = 0,
    this.sugar = 0,
    this.sodium = 0,
  });

  /// Оценка качества 0–100.
  final double score;
  final double fiber;
  final double sugar;

  /// Натрий в граммах (так хранит бэкенд).
  final double sodium;

  factory Micros.fromJson(Object? json) {
    if (json is! Map) return const Micros();
    return Micros(
      score: _num(json['score']),
      fiber: _num(json['fiber']),
      sugar: _num(json['sugar']),
      sodium: _num(json['sodium']),
    );
  }
}

class Meal {
  const Meal({
    required this.id,
    required this.time,
    required this.status,
    this.name,
    this.photoUrl,
    this.macros = Macros.zero,
    this.micros = const Micros(),
    this.nutrients = Nutrients.empty,
    this.hasPhoto = false,
  });

  final String id;

  /// Когда съедено (или когда создано, если время не указано).
  final DateTime time;
  final String status;
  final String? name;
  final String? photoUrl;
  final Macros macros;
  final Micros micros;
  final Nutrients nutrients;

  /// Блюдо распознано по фото: только такое можно «исправить».
  final bool hasPhoto;

  /// Анализ ещё идёт — показываем скелетон.
  bool get isProcessing => status != 'done';

  factory Meal.fromJson(Map json) {
    final eatenAt = json['eatenAt'] ?? json['_creationTime'];
    return Meal(
      id: json['_id'] as String,
      time: DateTime.fromMillisecondsSinceEpoch(_num(eatenAt).round()),
      status: (json['status'] as String?) ?? 'done',
      name: json['name'] as String?,
      photoUrl: json['photoUrl'] as String?,
      macros: Macros.fromJson(json['totalMacros']),
      micros: Micros.fromJson(json['totalMicros']),
      nutrients: Nutrients.fromJson(json['totalNutrients']),
      hasPhoto: json['photoStorageId'] != null || json['photoUrl'] != null,
    );
  }
}

/// Итоги дня по списку приёмов пищи.
class DayTotals {
  const DayTotals(this.macros, this.micros);

  final Macros macros;
  final Micros micros;

  factory DayTotals.of(List<Meal> meals) {
    var macros = Macros.zero;
    var fiber = 0.0, sugar = 0.0, sodium = 0.0, weightedScore = 0.0;
    for (final m in meals) {
      macros = macros + m.macros;
      fiber += m.micros.fiber;
      sugar += m.micros.sugar;
      sodium += m.micros.sodium;
      // Качество дня — среднее по блюдам, взвешенное по калориям.
      weightedScore += m.micros.score * m.macros.calories;
    }
    final score = macros.calories > 0 ? weightedScore / macros.calories : 0.0;
    return DayTotals(
      macros,
      Micros(score: score, fiber: fiber, sugar: sugar, sodium: sodium),
    );
  }
}

double _num(Object? v) => v is num ? v.toDouble() : 0;

/// Доля value от target, обрезанная до [0, 1].
double ratio(double value, double target) =>
    target <= 0 ? 0 : (value / target).clamp(0.0, 1.0);
