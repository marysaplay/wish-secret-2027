import 'package:flutter_test/flutter_test.dart';
import 'package:wish_secret_2027/core/utils/zodiac_calculator.dart';

void main() {
  test('Проверка определения знака зодиака по дате рождения', () {
    final sign = ZodiacCalculator.fromBirthDate(DateTime(1995, 8, 10));
    expect(sign, ZodiacSign.leo);
  });
}
