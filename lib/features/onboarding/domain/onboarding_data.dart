/// Ответы онбординга. Поля совпадают с `profiles.data` в Convex,
/// значения enum — с литералами схемы (`wire`).
library;

enum Sex {
  male('male', 'Мужской'),
  female('female', 'Женский');

  const Sex(this.wire, this.label);
  final String wire;
  final String label;
}

enum WeeklyWorkouts {
  low('0-2', '0–2 в неделю', 'Иногда или никогда'),
  medium('3-5', '3–5 в неделю', 'Регулярно'),
  high('6+', '6 и больше', 'Почти каждый день');

  const WeeklyWorkouts(this.wire, this.label, this.hint);
  final String wire;
  final String label;
  final String hint;
}

enum ActivityLevel {
  low('low', 'Низкая', 'Сидячая работа, мало хожу'),
  medium('medium', 'Средняя', 'Много хожу или стою'),
  high('high', 'Высокая', 'Физический труд, весь день на ногах');

  const ActivityLevel(this.wire, this.label, this.hint);
  final String wire;
  final String label;
  final String hint;
}

enum Experience {
  none('none', 'Нет опыта'),
  beginner('beginner', 'Новичок', 'Меньше года'),
  intermediate('intermediate', 'Средний', '1–3 года'),
  advanced('advanced', 'Опытный', 'Больше 3 лет');

  const Experience(this.wire, this.label, [this.hint]);
  final String wire;
  final String label;
  final String? hint;
}

enum Goal {
  lose('lose', 'Снизить вес'),
  maintain('maintain', 'Сохранить вес'),
  gain('gain', 'Набрать вес');

  const Goal(this.wire, this.label);
  final String wire;
  final String label;
}

enum GoalTrack {
  weightControl('weightControl', 'Контроль веса', 'Калории и БЖУ под цель'),
  glucometer('glucometer', 'Контроль сахара', 'Глюкоза, давление и питание'),
  biohacking('biohacking', 'Здоровое питание', 'Микроэлементы и качество еды');

  const GoalTrack(this.wire, this.label, this.hint);
  final String wire;
  final String label;
  final String hint;
}

enum GlucometerType {
  diabetes1('diabetes1', 'Диабет 1 типа'),
  diabetes2('diabetes2', 'Диабет 2 типа'),
  sugarControl('sugarControl', 'Слежу за сахаром без диагноза');

  const GlucometerType(this.wire, this.label);
  final String wire;
  final String label;
}

enum Training {
  none('none', 'Не тренируюсь'),
  lifting('lifting', 'Силовые'),
  cardio('cardio', 'Кардио'),
  both('both', 'Силовые и кардио');

  const Training(this.wire, this.label);
  final String wire;
  final String label;
}

/// Цели на день, как их возвращает `nutrition/computeNutritionTargets`.
class NutritionTargets {
  const NutritionTargets({
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
  });

  final double calories;
  final double carbs;
  final double protein;
  final double fat;

  /// Цели по умолчанию, пока профиль не загружен (как на бэкенде).
  static const fallback = NutritionTargets(
    calories: 2120,
    carbs: 200,
    protein: 150,
    fat: 80,
  );

  factory NutritionTargets.fromJson(Map<String, dynamic> json) =>
      NutritionTargets(
        calories: (json['calories'] as num).toDouble(),
        carbs: (json['carbs'] as num).toDouble(),
        protein: (json['protein'] as num).toDouble(),
        fat: (json['fat'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
    'calories': calories,
    'carbs': carbs,
    'protein': protein,
    'fat': fat,
  };
}

class OnboardingData {
  const OnboardingData({
    this.sex,
    this.birthDate,
    this.heightCm = 170,
    this.weightKg = 70,
    this.weeklyWorkouts,
    this.activityLevel,
    this.liftingExperience,
    this.cardioExperience,
    this.goal,
    this.targetWeightKg,
    this.weightChangeRate = 0.5,
    this.goalTrack,
    this.glucometerType,
    this.training,
    this.name = '',
  });

  final Sex? sex;
  final DateTime? birthDate;
  final double heightCm;
  final double weightKg;
  final WeeklyWorkouts? weeklyWorkouts;
  final ActivityLevel? activityLevel;
  final Experience? liftingExperience;
  final Experience? cardioExperience;
  final Goal? goal;
  final double? targetWeightKg;

  /// Кг в неделю, 0.1–1.5.
  final double weightChangeRate;
  final GoalTrack? goalTrack;
  final GlucometerType? glucometerType;
  final Training? training;
  final String name;

  OnboardingData copyWith({
    Sex? sex,
    DateTime? birthDate,
    double? heightCm,
    double? weightKg,
    WeeklyWorkouts? weeklyWorkouts,
    ActivityLevel? activityLevel,
    Experience? liftingExperience,
    Experience? cardioExperience,
    Goal? goal,
    double? targetWeightKg,
    double? weightChangeRate,
    GoalTrack? goalTrack,
    GlucometerType? glucometerType,
    Training? training,
    String? name,
  }) => OnboardingData(
    sex: sex ?? this.sex,
    birthDate: birthDate ?? this.birthDate,
    heightCm: heightCm ?? this.heightCm,
    weightKg: weightKg ?? this.weightKg,
    weeklyWorkouts: weeklyWorkouts ?? this.weeklyWorkouts,
    activityLevel: activityLevel ?? this.activityLevel,
    liftingExperience: liftingExperience ?? this.liftingExperience,
    cardioExperience: cardioExperience ?? this.cardioExperience,
    goal: goal ?? this.goal,
    targetWeightKg: targetWeightKg ?? this.targetWeightKg,
    weightChangeRate: weightChangeRate ?? this.weightChangeRate,
    goalTrack: goalTrack ?? this.goalTrack,
    glucometerType: glucometerType ?? this.glucometerType,
    training: training ?? this.training,
    name: name ?? this.name,
  );

  /// Целевой вес: при «сохранить» равен текущему.
  double get effectiveTargetWeight =>
      goal == Goal.maintain ? weightKg : (targetWeightKg ?? weightKg);

  /// Аргументы `nutrition/computeNutritionTargets`.
  /// Опыт для бэкенда: если такие тренировки не выбраны — «нет опыта».
  Experience get _lifting =>
      training == Training.lifting || training == Training.both
      ? liftingExperience ?? Experience.none
      : Experience.none;
  Experience get _cardio =>
      training == Training.cardio || training == Training.both
      ? cardioExperience ?? Experience.none
      : Experience.none;

  Map<String, dynamic> toTargetsArgs() => {
    'sex': sex!.wire,
    'birthDate': birthDate!.millisecondsSinceEpoch.toDouble(),
    'height': heightCm / 100,
    'weight': weightKg,
    'activityLevel': activityLevel!.wire,
    'weeklyWorkouts': weeklyWorkouts!.wire,
    'training': training!.wire,
    'goal': goal!.wire,
    'liftingExperience': _lifting.wire,
    'cardioExperience': _cardio.wire,
    'weightChangeRate': weightChangeRate,
  };

  /// `profiles.data` для `profiles/completeOnboarding`. Рост — в метрах.
  Map<String, dynamic> toProfileData() => {
    'measurementSystem': 'metric',
    'sex': sex!.wire,
    'birthDate': birthDate!.millisecondsSinceEpoch.toDouble(),
    'height': heightCm / 100,
    'weight': weightKg,
    'weeklyWorkouts': weeklyWorkouts!.wire,
    'activityLevel': activityLevel!.wire,
    'liftingExperience': _lifting.wire,
    'cardioExperience': _cardio.wire,
    'goalTrack': goalTrack!.wire,
    if (goalTrack == GoalTrack.glucometer)
      'glucometerType': glucometerType!.wire,
    'goal': goal!.wire,
    'targetWeight': effectiveTargetWeight,
    'weightChangeRate': weightChangeRate,
    'training': training!.wire,
  };
}
