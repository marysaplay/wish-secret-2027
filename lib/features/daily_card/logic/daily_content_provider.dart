import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/season/season_manager.dart';
import '../../../core/utils/zodiac_calculator.dart';
import '../../../services/storage_service.dart';

class DailyContentProvider {
  DailyContentProvider._();

  static String get _todayKey =>
      DateFormat('yyyy-MM-dd').format(DateTime.now());

  /// Возвращает закрепленную на сегодня аффирмацию (без повторов по базе)
  static Future<String> getTodayAffirmation() async {
    final storage = StorageService();
    final savedDate = storage.getString('daily_aff_date');
    final savedText = storage.getString('daily_aff_text');

    if (savedDate == _todayKey && savedText != null && savedText.isNotEmpty) {
      return savedText;
    }

    final bool isNy = SeasonManager().isNewYearActive();
    final String assetPath = isNy
        ? 'assets/data/affirmations_ny.json'
        : 'assets/data/affirmations_base.json';

    List<String> pool = [];
    try {
      final raw = await rootBundle.loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        pool = decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {
      pool = [
        'Мои самые смелые мечты на 2027 год уже получили зеленый свет от Вселенной.',
        'Я разрешаю себе жить в комфорте, красоте и финансовом спокойствии.',
      ];
    }

    // Исключаем уже показанные фразы
    final usedIndices = storage.getStringList('used_aff_indices_$isNy');
    final availableIndices = <int>[];
    for (int i = 0; i < pool.length; i++) {
      if (!usedIndices.contains(i.toString())) {
        availableIndices.add(i);
      }
    }

    final int chosenIndex = availableIndices.isNotEmpty
        ? availableIndices[Random().nextInt(availableIndices.length)]
        : Random().nextInt(pool.length);

    if (availableIndices.isEmpty) {
      usedIndices.clear();
    }
    usedIndices.add(chosenIndex.toString());

    final String chosenText = pool[chosenIndex];
    await storage.setStringList('used_aff_indices_$isNy', usedIndices);
    await storage.setString('daily_aff_date', _todayKey);
    await storage.setString('daily_aff_text', chosenText);

    return chosenText;
  }

  /// Возвращает персональный прогноз по знаку зодиака на сегодня
  static Future<String> getTodayZodiacForecast(
    ZodiacSign sign, {
    bool isGuestSign = false,
  }) async {
    final storage = StorageService();
    final cacheKey = 'daily_zodiac_${sign.keyName}';

    if (!isGuestSign &&
        storage.getString('daily_zodiac_date_${sign.keyName}') == _todayKey) {
      final cached = storage.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) return cached;
    }

    List<String> signPool = [];
    try {
      final raw = await rootBundle.loadString(
        'assets/data/zodiac_forecasts.json',
      );
      final Map<String, dynamic> decoded = jsonDecode(raw);
      final list = decoded[sign.keyName];
      if (list is List) {
        signPool = list.map((e) => e.toString()).toList();
      }
    } catch (_) {
      signPool = [
        'В 2027 году энергия Красной Огненной Козы помогает воплотить твои самые красивые мечты в реальность.',
      ];
    }

    final chosen = signPool[Random().nextInt(signPool.length)];
    if (!isGuestSign) {
      await storage.setString('daily_zodiac_date_${sign.keyName}', _todayKey);
      await storage.setString(cacheKey, chosen);
    }
    return chosen;
  }
}
