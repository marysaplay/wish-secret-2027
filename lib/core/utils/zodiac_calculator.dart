enum ZodiacElement {
  fire('Стихия Огня'),
  earth('Стихия Земли'),
  air('Стихия Воздуха'),
  water('Стихия Воды');

  final String title;
  const ZodiacElement(this.title);
}

enum ZodiacSign {
  aries(
    keyName: 'aries',
    russianName: 'Овен',
    symbol: '♈',
    element: ZodiacElement.fire,
    iconPath: 'assets/ui/zodiac/z_aries.svg',
    dateRange: '21 марта — 19 апреля',
  ),
  taurus(
    keyName: 'taurus',
    russianName: 'Телец',
    symbol: '♉',
    element: ZodiacElement.earth,
    iconPath: 'assets/ui/zodiac/z_taurus.svg',
    dateRange: '20 апреля — 20 мая',
  ),
  gemini(
    keyName: 'gemini',
    russianName: 'Близнецы',
    symbol: '♊',
    element: ZodiacElement.air,
    iconPath: 'assets/ui/zodiac/z_gemini.svg',
    dateRange: '21 мая — 20 июня',
  ),
  cancer(
    keyName: 'cancer',
    russianName: 'Рак',
    symbol: '♋',
    element: ZodiacElement.water,
    iconPath: 'assets/ui/zodiac/z_cancer.svg',
    dateRange: '21 июня — 22 июля',
  ),
  leo(
    keyName: 'leo',
    russianName: 'Лев',
    symbol: '♌',
    element: ZodiacElement.fire,
    iconPath: 'assets/ui/zodiac/z_leo.svg',
    dateRange: '23 июля — 22 августа',
  ),
  virgo(
    keyName: 'virgo',
    russianName: 'Дева',
    symbol: '♍',
    element: ZodiacElement.earth,
    iconPath: 'assets/ui/zodiac/z_virgo.svg',
    dateRange: '23 августа — 22 сентября',
  ),
  libra(
    keyName: 'libra',
    russianName: 'Весы',
    symbol: '♎',
    element: ZodiacElement.air,
    iconPath: 'assets/ui/zodiac/z_libra.svg',
    dateRange: '23 сентября — 22 октября',
  ),
  scorpio(
    keyName: 'scorpio',
    russianName: 'Скорпион',
    symbol: '♏',
    element: ZodiacElement.water,
    iconPath: 'assets/ui/zodiac/z_scorpio.svg',
    dateRange: '23 октября — 21 ноября',
  ),
  sagittarius(
    keyName: 'sagittarius',
    russianName: 'Стрелец',
    symbol: '♐',
    element: ZodiacElement.fire,
    iconPath: 'assets/ui/zodiac/z_sagittarius.svg',
    dateRange: '22 ноября — 21 декабря',
  ),
  capricorn(
    keyName: 'capricorn',
    russianName: 'Козерог',
    symbol: '♑',
    element: ZodiacElement.earth,
    iconPath: 'assets/ui/zodiac/z_capricorn.svg',
    dateRange: '22 декабря — 19 января',
  ),
  aquarius(
    keyName: 'aquarius',
    russianName: 'Водолей',
    symbol: '♒',
    element: ZodiacElement.air,
    iconPath: 'assets/ui/zodiac/z_aquarius.svg',
    dateRange: '20 января — 18 февраля',
  ),
  pisces(
    keyName: 'pisces',
    russianName: 'Рыбы',
    symbol: '♓',
    element: ZodiacElement.water,
    iconPath: 'assets/ui/zodiac/z_pisces.svg',
    dateRange: '19 февраля — 20 марта',
  );

  final String keyName;
  final String russianName;
  final String symbol;
  final ZodiacElement element;
  final String iconPath;
  final String dateRange;

  const ZodiacSign({
    required this.keyName,
    required this.russianName,
    required this.symbol,
    required this.element,
    required this.iconPath,
    required this.dateRange,
  });
}

class ZodiacCalculator {
  ZodiacCalculator._();

  /// Вычисляет знак зодиака по дате рождения
  static ZodiacSign fromBirthDate(DateTime date) {
    final int month = date.month;
    final int day = date.day;

    if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) {
      return ZodiacSign.aries;
    } else if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) {
      return ZodiacSign.taurus;
    } else if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) {
      return ZodiacSign.gemini;
    } else if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) {
      return ZodiacSign.cancer;
    } else if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) {
      return ZodiacSign.leo;
    } else if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) {
      return ZodiacSign.virgo;
    } else if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) {
      return ZodiacSign.libra;
    } else if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) {
      return ZodiacSign.scorpio;
    } else if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) {
      return ZodiacSign.sagittarius;
    } else if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) {
      return ZodiacSign.capricorn;
    } else if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) {
      return ZodiacSign.aquarius;
    } else {
      return ZodiacSign.pisces;
    }
  }

  /// Поиск знака по строковому ключу из хранилища или базы данных
  static ZodiacSign? fromKey(String? key) {
    if (key == null || key.isEmpty) return null;
    for (final sign in ZodiacSign.values) {
      if (sign.keyName == key) return sign;
    }
    return null;
  }

  /// Генератор описания совместимости для «Карты совпадения 2027»
  static String getPairCompatibilityHint(ZodiacSign first, ZodiacSign second) {
    if (first == second) {
      return '${first.russianName} + ${second.russianName}: полное зеркальное понимание и общие мечты в 2027 году.';
    }
    if (first.element == second.element) {
      return '${first.russianName} + ${second.russianName}: союз одной стихии (${first.element.title}), где цели достигаются легко и в потоке.';
    }
    final pair = {first.element, second.element};
    if (pair.contains(ZodiacElement.fire) && pair.contains(ZodiacElement.air)) {
      return '${first.russianName} + ${second.russianName}: искра вдохновения, яркие поездки и смелые идеи на 2027 год.';
    }
    if (pair.contains(ZodiacElement.earth) &&
        pair.contains(ZodiacElement.water)) {
      return '${first.russianName} + ${second.russianName}: гармония уюта, финансовой опоры и глубокой душевной близости.';
    }
    return '${first.russianName} + ${second.russianName}: идеальный баланс разных качеств, который притянет удачу в 2027 году.';
  }
}
