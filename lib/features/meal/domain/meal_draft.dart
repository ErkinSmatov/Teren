/// Ингредиент, который человек проверяет перед сохранением блюда.
class DraftItem {
  DraftItem({required this.name, required this.grams, this.searchName})
    : id = '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  static int _seq = 0;

  final String id;

  /// Название на русском, как его видит человек.
  final String name;

  /// Английское название от ИИ для поиска в базе продуктов.
  /// Сбрасывается, когда человек правит название вручную.
  final String? searchName;
  final int grams;

  DraftItem copyWith({String? name, int? grams, bool clearSearch = false}) =>
      DraftItem._(
        id,
        name ?? this.name,
        grams ?? this.grams,
        clearSearch ? null : searchName,
      );

  DraftItem._(this.id, this.name, this.grams, this.searchName);

  bool get isValid => name.trim().isNotEmpty;

  factory DraftItem.fromDetected(Map<String, dynamic> j) => DraftItem(
    name: (j['nameRu'] as String?) ?? j['name'] as String,
    searchName: j['name'] as String?,
    grams: (j['grams'] as num).round(),
  );

  Map<String, dynamic> toConfirmJson() => {
    'name': searchName ?? name.trim(),
    'nameRu': name.trim(),
    'grams': grams.toDouble(),
  };
}

/// Что распознал ИИ: название и ингредиенты.
class DetectedMeal {
  const DetectedMeal({required this.name, required this.items});

  final String name;
  final List<DraftItem> items;

  factory DetectedMeal.fromJson(Map<String, dynamic> j) => DetectedMeal(
    name: (j['mealName'] as String?) ?? '',
    items: [
      for (final i in (j['items'] as List? ?? const []))
        DraftItem.fromDetected(Map<String, dynamic>.from(i as Map)),
    ],
  );
}
