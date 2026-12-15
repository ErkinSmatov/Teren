/// Подробный состав для экрана «Нутриенты».
///
/// Бэкенд хранит всё в граммах (поле `totalNutrients` у блюда,
/// `nutrientsPer100g` у ингредиента): `{группа: {показатель: граммы}}`.
class Nutrients {
  const Nutrients(this._grams);

  final Map<String, Map<String, double>> _grams;

  static const empty = Nutrients({});

  factory Nutrients.fromJson(Object? json) {
    if (json is! Map) return empty;
    return Nutrients({
      for (final MapEntry(:key, :value) in json.entries)
        if (value is Map)
          key as String: {
            for (final m in value.entries)
              if (m.value is num) m.key as String: (m.value as num).toDouble(),
          },
    });
  }

  /// Граммы показателя; неизвестный показатель — 0.
  double grams(String group, String metric) => _grams[group]?[metric] ?? 0;

  Nutrients operator +(Nutrients o) {
    final out = <String, Map<String, double>>{};
    for (final source in [_grams, o._grams]) {
      source.forEach((group, metrics) {
        final target = out.putIfAbsent(group, () => {});
        metrics.forEach((k, v) => target[k] = (target[k] ?? 0) + v);
      });
    }
    return Nutrients(out);
  }

  Nutrients scale(double factor) => Nutrients({
    for (final MapEntry(key: group, value: metrics) in _grams.entries)
      group: {for (final m in metrics.entries) m.key: m.value * factor},
  });

  static Nutrients sum(Iterable<Nutrients> all) =>
      all.fold(empty, (acc, n) => acc + n);
}

/// Единица показа и множитель от граммов.
enum NutrientUnit {
  g('г', 1),
  mg('мг', 1e3),
  mcg('мкг', 1e6),
  ml('мл', 1),
  iu('МЕ', 1);

  const NutrientUnit(this.label, this.perGram);

  final String label;
  final double perGram;
}

/// Показатель на экране: подпись, единица и ориентир на день
/// (диапазон нормы взрослого и верх шкалы).
class NutrientMetric {
  const NutrientMetric(
    this.key,
    this.label,
    this.unit,
    this.low,
    this.high,
    this.scaleMax,
  );

  final String key;
  final String label;
  final NutrientUnit unit;
  final double low;
  final double high;
  final double scaleMax;
}

enum NutrientGroupTone { carb, fat, protein, violet, blue, neutral }

class NutrientGroup {
  const NutrientGroup(this.key, this.title, this.tone, this.metrics);

  final String key;
  final String title;
  final NutrientGroupTone tone;
  final List<NutrientMetric> metrics;
}

/// Ориентиры взяты из рекомендаций ВОЗ и NIH для взрослых.
/// Это подсказка, а не медицинская норма.
const nutrientGroups = <NutrientGroup>[
  NutrientGroup('carbs', 'Углеводы', NutrientGroupTone.carb, [
    NutrientMetric('total', 'Всего', NutrientUnit.g, 225, 325, 400),
    NutrientMetric('net', 'Усваиваемые', NutrientUnit.g, 200, 300, 350),
    NutrientMetric('fiber', 'Клетчатка', NutrientUnit.g, 25, 40, 60),
    NutrientMetric('sugar', 'Сахар', NutrientUnit.g, 0, 50, 100),
  ]),
  NutrientGroup('fats', 'Жиры', NutrientGroupTone.fat, [
    NutrientMetric('total', 'Всего', NutrientUnit.g, 44, 78, 120),
    NutrientMetric('saturated', 'Насыщенные', NutrientUnit.g, 0, 22, 50),
    NutrientMetric(
      'monounsaturated',
      'Мононенасыщенные',
      NutrientUnit.g,
      25,
      45,
      80,
    ),
    NutrientMetric(
      'polyunsaturated',
      'Полиненасыщенные',
      NutrientUnit.g,
      12,
      22,
      40,
    ),
    NutrientMetric('trans', 'Трансжиры', NutrientUnit.g, 0, 2, 5),
    NutrientMetric('cholesterol', 'Холестерин', NutrientUnit.mg, 0, 300, 600),
  ]),
  NutrientGroup('protein', 'Белки', NutrientGroupTone.protein, [
    NutrientMetric('total', 'Всего', NutrientUnit.g, 60, 150, 220),
    NutrientMetric('leucine', 'Лейцин', NutrientUnit.g, 3, 10, 15),
    NutrientMetric('isoleucine', 'Изолейцин', NutrientUnit.g, 1.5, 6, 10),
    NutrientMetric('valine', 'Валин', NutrientUnit.g, 2, 6, 10),
    NutrientMetric('tryptophan', 'Триптофан', NutrientUnit.g, 0.5, 1.5, 3),
  ]),
  NutrientGroup('vitamins', 'Витамины', NutrientGroupTone.violet, [
    NutrientMetric('a', 'A', NutrientUnit.mcg, 700, 1500, 3000),
    NutrientMetric('b9', 'B9 (фолат)', NutrientUnit.mcg, 400, 800, 1200),
    NutrientMetric('b12', 'B12', NutrientUnit.mcg, 2.4, 10, 25),
    NutrientMetric('c', 'C', NutrientUnit.mg, 75, 200, 1000),
    NutrientMetric('d', 'D', NutrientUnit.iu, 600, 2000, 4000),
    NutrientMetric('e', 'E', NutrientUnit.mg, 15, 30, 50),
    NutrientMetric('k', 'K', NutrientUnit.mcg, 90, 150, 300),
  ]),
  NutrientGroup('minerals', 'Минералы', NutrientGroupTone.blue, [
    NutrientMetric('sodium', 'Натрий', NutrientUnit.mg, 1500, 2300, 4000),
    NutrientMetric('potassium', 'Калий', NutrientUnit.mg, 3000, 4700, 6000),
    NutrientMetric('magnesium', 'Магний', NutrientUnit.mg, 320, 420, 800),
    NutrientMetric('calcium', 'Кальций', NutrientUnit.mg, 1000, 1500, 2500),
    NutrientMetric('iron', 'Железо', NutrientUnit.mg, 8, 18, 45),
    NutrientMetric('zinc', 'Цинк', NutrientUnit.mg, 11, 25, 40),
  ]),
  NutrientGroup('other', 'Другое', NutrientGroupTone.neutral, [
    NutrientMetric('water', 'Вода', NutrientUnit.ml, 2000, 3500, 5000),
    NutrientMetric('caffeine', 'Кофеин', NutrientUnit.mg, 0, 400, 600),
    NutrientMetric('alcohol', 'Алкоголь', NutrientUnit.g, 0, 15, 100),
  ]),
];
