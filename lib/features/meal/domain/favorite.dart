import 'meal_draft.dart';

/// Блюдо из избранного: название, ингредиенты и, если было, фото.
class Favorite {
  const Favorite({
    required this.id,
    required this.name,
    required this.items,
    this.photoStorageId,
    this.photoUrl,
  });

  final String id;
  final String name;
  final List<FavoriteItem> items;
  final String? photoStorageId;
  final String? photoUrl;

  /// Строка-подсказка под названием: «Гречка · 200 г, Огурец · 100 г».
  String get summary =>
      items.map((i) => '${i.displayName} · ${i.grams} г').join(', ');

  /// Черновик для экрана проверки: граммы можно поменять перед записью.
  List<DraftItem> toDraft() => [
    for (final i in items)
      DraftItem(name: i.displayName, searchName: i.name, grams: i.grams),
  ];

  factory Favorite.fromJson(Map<String, dynamic> j) => Favorite(
    id: j['_id'] as String,
    name: (j['name'] as String?) ?? 'Блюдо',
    items: [
      for (final i in (j['items'] as List? ?? const []))
        FavoriteItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ],
    photoStorageId: j['photoStorageId'] as String?,
    photoUrl: j['photoUrl'] as String?,
  );
}

class FavoriteItem {
  const FavoriteItem({required this.name, required this.grams, this.nameRu});

  final String name;
  final String? nameRu;
  final int grams;

  String get displayName => nameRu ?? name;

  factory FavoriteItem.fromJson(Map<String, dynamic> j) => FavoriteItem(
    name: j['name'] as String,
    nameRu: j['nameRu'] as String?,
    grams: (j['grams'] as num).round(),
  );
}
