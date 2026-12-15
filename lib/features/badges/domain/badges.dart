/// Достижения. Пороги совпадают с бэкендом (badges/checkAndAwardBadges).
enum BadgeType {
  streak('streak'),
  mealCount('mealCount');

  const BadgeType(this.api);

  final String api;

  static BadgeType? fromApi(Object? v) =>
      values.where((t) => t.api == v).firstOrNull;
}

class BadgeDefinition {
  const BadgeDefinition(this.type, this.threshold, this.name, this.description);

  final BadgeType type;
  final int threshold;
  final String name;
  final String description;
}

const badgeDefinitions = [
  BadgeDefinition(
    BadgeType.streak,
    7,
    'Неделя в строю',
    '7 дней подряд с записанными приёмами пищи',
  ),
  BadgeDefinition(
    BadgeType.streak,
    30,
    'Месяц дисциплины',
    '30 дней подряд с записанными приёмами пищи',
  ),
  BadgeDefinition(
    BadgeType.streak,
    100,
    'Сотня дней',
    '100 дней подряд с записанными приёмами пищи',
  ),
  BadgeDefinition(
    BadgeType.mealCount,
    10,
    'Первый десяток',
    '10 записанных приёмов пищи',
  ),
  BadgeDefinition(
    BadgeType.mealCount,
    50,
    'Полсотни',
    '50 записанных приёмов пищи',
  ),
  BadgeDefinition(
    BadgeType.mealCount,
    100,
    'Сто приёмов',
    '100 записанных приёмов пищи',
  ),
];

BadgeDefinition? findBadge(BadgeType? type, num? threshold) => badgeDefinitions
    .where((d) => d.type == type && d.threshold == threshold)
    .firstOrNull;

/// Полученное достижение из базы.
class EarnedBadge {
  const EarnedBadge({
    required this.id,
    required this.type,
    required this.threshold,
    required this.earnedAt,
  });

  factory EarnedBadge.fromJson(Map json) => EarnedBadge(
    id: json['_id'] as String,
    type: BadgeType.fromApi(json['type']),
    threshold: (json['threshold'] as num).toInt(),
    earnedAt: DateTime.fromMillisecondsSinceEpoch(
      (json['earnedAt'] as num).toInt(),
    ),
  );

  final String id;
  final BadgeType? type;
  final int threshold;
  final DateTime earnedAt;

  BadgeDefinition? get definition => findBadge(type, threshold);
}
