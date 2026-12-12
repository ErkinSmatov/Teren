/// Страна для входа по номеру: код, длина местного номера и то,
/// как его делить на группы при показе.
class PhoneCountry {
  const PhoneCountry({
    required this.iso,
    required this.name,
    required this.flag,
    required this.dialCode,
    required this.groups,
  });

  final String iso;
  final String name;
  final String flag;
  final String dialCode;

  /// Размеры групп цифр местного номера, например [3, 3, 2, 2].
  final List<int> groups;

  int get length => groups.fold(0, (a, b) => a + b);

  /// Только цифры местного номера из того, что ввёл человек.
  /// Убирает код страны, если его вставили с «+», а для +7 — ведущие 7 или 8.
  String digitsFrom(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (input.trimLeft().startsWith('+') && digits.startsWith(dialCode)) {
      digits = digits.substring(dialCode.length);
    } else if (dialCode == '7' &&
        digits.length == length + 1 &&
        (digits.startsWith('7') || digits.startsWith('8'))) {
      // Вставили номер целиком, вроде 8 707 123 45 67.
      digits = digits.substring(1);
    }
    return digits.length > length ? digits.substring(0, length) : digits;
  }

  /// «707 123 45 67» — местный номер группами, без кода страны.
  String format(String digits) {
    final parts = <String>[];
    var start = 0;
    for (final size in groups) {
      if (start >= digits.length) break;
      final end = (start + size).clamp(0, digits.length);
      parts.add(digits.substring(start, end));
      start = end;
    }
    return parts.join(' ');
  }

  bool isComplete(String digits) => digits.length == length;

  /// Номер в формате E.164: +77071234567.
  String e164(String digits) => '+$dialCode$digits';
}

/// Страны, где сейчас работает приложение. Первая — по умолчанию.
const phoneCountries = <PhoneCountry>[
  PhoneCountry(
    iso: 'KZ',
    name: 'Казахстан',
    flag: '🇰🇿',
    dialCode: '7',
    groups: [3, 3, 2, 2],
  ),
  PhoneCountry(
    iso: 'RU',
    name: 'Россия',
    flag: '🇷🇺',
    dialCode: '7',
    groups: [3, 3, 2, 2],
  ),
  PhoneCountry(
    iso: 'UZ',
    name: 'Узбекистан',
    flag: '🇺🇿',
    dialCode: '998',
    groups: [2, 3, 2, 2],
  ),
  PhoneCountry(
    iso: 'KG',
    name: 'Кыргызстан',
    flag: '🇰🇬',
    dialCode: '996',
    groups: [3, 3, 3],
  ),
  PhoneCountry(
    iso: 'TJ',
    name: 'Таджикистан',
    flag: '🇹🇯',
    dialCode: '992',
    groups: [2, 3, 2, 2],
  ),
  PhoneCountry(
    iso: 'AZ',
    name: 'Азербайджан',
    flag: '🇦🇿',
    dialCode: '994',
    groups: [2, 3, 2, 2],
  ),
  PhoneCountry(
    iso: 'GE',
    name: 'Грузия',
    flag: '🇬🇪',
    dialCode: '995',
    groups: [3, 3, 3],
  ),
  PhoneCountry(
    iso: 'BY',
    name: 'Беларусь',
    flag: '🇧🇾',
    dialCode: '375',
    groups: [2, 3, 2, 2],
  ),
  PhoneCountry(
    iso: 'AM',
    name: 'Армения',
    flag: '🇦🇲',
    dialCode: '374',
    groups: [2, 3, 3],
  ),
  PhoneCountry(
    iso: 'MD',
    name: 'Молдова',
    flag: '🇲🇩',
    dialCode: '373',
    groups: [2, 3, 3],
  ),
  PhoneCountry(
    iso: 'TM',
    name: 'Туркменистан',
    flag: '🇹🇲',
    dialCode: '993',
    groups: [2, 3, 3],
  ),
];
