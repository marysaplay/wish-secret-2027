import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  static const int baseMaxEnergy = 100;
  static const int energyRegenIntervalMs =
      2 * 60 * 1000; // +1 ⚡ каждые 2 минуты

  late SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  bool _isInitialized = false;

  // Кэш защищенных лимитов для синхронного доступа в UI
  int _maxPhotoSlots = 3;
  int _remainingRedesigns = 2;
  bool _isWatermarkRemoved = false;
  bool _hasPremiumBalanceSet = false;

  int get maxPhotoSlots => _maxPhotoSlots;
  int get remainingRedesigns => _remainingRedesigns;
  bool get isWatermarkRemoved => _isWatermarkRemoved;
  bool get hasPremiumBalanceSet => _hasPremiumBalanceSet;

  Future<void> init() async {
    if (_isInitialized) return;
    _prefs = await SharedPreferences.getInstance();

    // Генерируем гостевой UUID при самом первом запуске игры
    if (!_prefs.containsKey('guest_user_id')) {
      await _prefs.setString('guest_user_id', const Uuid().v4());
      await _prefs.setInt('energy', baseMaxEnergy);
      await _prefs.setInt('stardust', 50);
      await _prefs.setInt('crystals', 10);
      await _prefs.setInt(
        'energy_last_regen_ms',
        DateTime.now().millisecondsSinceEpoch,
      );
    }

    await _loadSecureLimits();
    _isInitialized = true;

    // Пересчитываем энергию, накопившуюся за время, пока игра была закрыта
    await syncEnergyRegen();
  }

  /// Загрузка защищенных лимитов фото и купленных наборов
  Future<void> _loadSecureLimits() async {
    if (kIsWeb) {
      _maxPhotoSlots = _prefs.getInt('sec_max_photos') ?? 3;
      _remainingRedesigns = _prefs.getInt('sec_redesigns') ?? 2;
      _isWatermarkRemoved = _prefs.getBool('sec_no_watermark') ?? false;
      _hasPremiumBalanceSet = _prefs.getBool('sec_prem_balance') ?? false;
      return;
    }

    final photosStr = await _secureStorage.read(key: 'sec_max_photos');
    final redesignsStr = await _secureStorage.read(key: 'sec_redesigns');
    final watermarkStr = await _secureStorage.read(key: 'sec_no_watermark');
    final premSetStr = await _secureStorage.read(key: 'sec_prem_balance');

    _maxPhotoSlots = int.tryParse(photosStr ?? '') ?? 3;
    _remainingRedesigns = int.tryParse(redesignsStr ?? '') ?? 2;
    _isWatermarkRemoved = watermarkStr == 'true';
    _hasPremiumBalanceSet = premSetStr == 'true';
  }

  // =========================================================================
  // БАЗОВЫЕ МЕТОДЫ ЧТЕНИЯ / ЗАПИСИ
  // =========================================================================

  String get guestUserId => _prefs.getString('guest_user_id') ?? '';

  int getInt(String key, {int defaultValue = 0}) =>
      _prefs.getInt(key) ?? defaultValue;

  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);

  double getDouble(String key, {double defaultValue = 0.0}) =>
      _prefs.getDouble(key) ?? defaultValue;

  Future<void> setDouble(String key, double value) =>
      _prefs.setDouble(key, value);

  bool getBool(String key, {bool defaultValue = false}) =>
      _prefs.getBool(key) ?? defaultValue;

  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  String? getString(String key, {String? defaultValue}) =>
      _prefs.getString(key) ?? defaultValue;

  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  List<String> getStringList(String key) =>
      _prefs.getStringList(key) ?? <String>[];

  Future<void> setStringList(String key, List<String> value) =>
      _prefs.setStringList(key, value);

  // =========================================================================
  // ИГРОВЫЕ РЕСУРСЫ (ЭНЕРГИЯ С ОФЛАЙН-ВОССТАНОВЛЕНИЕМ, ЗВЕЗДНАЯ ПЫЛЬ, КРИСТАЛЛЫ)
  // =========================================================================

  /// Пересчет энергии по прошедшему времени (+1 ⚡ каждые 2 минуты до 100 ⚡)
  Future<void> syncEnergyRegen() async {
    final int current = getInt('energy', defaultValue: baseMaxEnergy);
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int lastMs = getInt('energy_last_regen_ms', defaultValue: nowMs);

    if (current >= baseMaxEnergy) {
      await setInt('energy_last_regen_ms', nowMs);
      return;
    }

    final int elapsedMs = nowMs - lastMs;
    if (elapsedMs < energyRegenIntervalMs) return;

    final int gained = elapsedMs ~/ energyRegenIntervalMs;
    final int updatedEnergy = (current + gained).clamp(0, baseMaxEnergy);

    await setInt('energy', updatedEnergy);

    if (updatedEnergy >= baseMaxEnergy) {
      await setInt('energy_last_regen_ms', nowMs);
    } else {
      final int remainderMs = elapsedMs % energyRegenIntervalMs;
      await setInt('energy_last_regen_ms', nowMs - remainderMs);
    }
  }

  /// Актуальный баланс энергии с учетом прошедших 2-минутных интервалов
  int get energy {
    final int current = getInt('energy', defaultValue: baseMaxEnergy);
    if (current >= baseMaxEnergy) return current;

    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int lastMs = getInt('energy_last_regen_ms', defaultValue: nowMs);
    final int elapsedMs = nowMs - lastMs;

    if (elapsedMs >= energyRegenIntervalMs) {
      final int gained = elapsedMs ~/ energyRegenIntervalMs;
      final int updated = (current + gained).clamp(0, baseMaxEnergy);
      syncEnergyRegen();
      return updated;
    }
    return current;
  }

  /// Оставшееся время в секундах до следующей +1 ⚡ (0, если энергия >= 100)
  int get secondsUntilNextEnergy {
    if (energy >= baseMaxEnergy) return 0;
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int lastMs = getInt('energy_last_regen_ms', defaultValue: nowMs);
    final int elapsedMs = (nowMs - lastMs).clamp(0, energyRegenIntervalMs);
    return ((energyRegenIntervalMs - elapsedMs) / 1000).ceil();
  }

  int get stardust => getInt('stardust', defaultValue: 50);
  int get crystals => getInt('crystals', defaultValue: 10);

  Future<void> addEnergy(int amount) async {
    await syncEnergyRegen();
    final int updated = (energy + amount).clamp(0, 9999);
    await setInt('energy', updated);
    if (updated >= baseMaxEnergy) {
      await setInt(
        'energy_last_regen_ms',
        DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  Future<bool> spendEnergy(int amount) async {
    await syncEnergyRegen();
    final int current = energy;
    if (current < amount) return false;

    final int updated = current - amount;
    await setInt('energy', updated);

    if (current >= baseMaxEnergy && updated < baseMaxEnergy) {
      await setInt(
        'energy_last_regen_ms',
        DateTime.now().millisecondsSinceEpoch,
      );
    }
    return true;
  }

  Future<void> addStardust(int amount) async {
    await setInt('stardust', stardust + amount);
  }

  Future<bool> spendStardust(int amount) async {
    if (stardust < amount) return false;
    await setInt('stardust', stardust - amount);
    return true;
  }

  Future<void> addCrystals(int amount) async {
    await setInt('crystals', crystals + amount);
  }

  Future<bool> spendCrystals(int amount) async {
    if (crystals < amount) return false;
    await setInt('crystals', crystals - amount);
    return true;
  }

  // =========================================================================
  // УПРАВЛЕНИЕ ЛИМИТАМИ ЛИЧНЫХ ФОТО И ПОКУПКАМИ ПАКЕТОВ
  // =========================================================================

  Future<void> _saveSecureInt(String key, int value) async {
    if (kIsWeb) {
      await _prefs.setInt(key, value);
    } else {
      await _secureStorage.write(key: key, value: value.toString());
    }
  }

  Future<void> _saveSecureBool(String key, bool value) async {
    if (kIsWeb) {
      await _prefs.setBool(key, value);
    } else {
      await _secureStorage.write(key: key, value: value.toString());
    }
  }

  /// Применение купленного фото-пакета («Вдохновение», «Архитектор 2027», «Безлимит»)
  Future<void> applyPhotoPackage({
    required int newMaxSlots,
    required int addRedesigns,
    bool removeWatermark = false,
    int bonusEnergy = 0,
  }) async {
    if (newMaxSlots > _maxPhotoSlots) {
      _maxPhotoSlots = newMaxSlots;
      await _saveSecureInt('sec_max_photos', _maxPhotoSlots);
    }
    _remainingRedesigns += addRedesigns;
    await _saveSecureInt('sec_redesigns', _remainingRedesigns);

    if (removeWatermark) {
      _isWatermarkRemoved = true;
      await _saveSecureBool('sec_no_watermark', true);
    }
    if (bonusEnergy > 0) {
      await addEnergy(bonusEnergy);
    }
  }

  /// Активация коллекционного премиум-набора «Эстетика Баланса 2027» (399 ₽)
  Future<void> activatePremiumBalanceSet() async {
    if (_hasPremiumBalanceSet) return;
    _hasPremiumBalanceSet = true;
    await _saveSecureBool('sec_prem_balance', true);

    // +2 слота под фото и +250 энергии по условиям ТЗ
    _maxPhotoSlots += 2;
    await _saveSecureInt('sec_max_photos', _maxPhotoSlots);
    await addEnergy(250);
  }

  /// Списание одной попытки переделки доски (999999 = безлимит)
  Future<bool> consumeRedesignAttempt() async {
    if (_remainingRedesigns >= 999999) return true;
    if (_remainingRedesigns <= 0) return false;

    _remainingRedesigns -= 1;
    await _saveSecureInt('sec_redesigns', _remainingRedesigns);
    return true;
  }

  // =========================================================================
  // ЕЖЕДНЕВНЫЕ РИТУАЛЫ («КАРТА ДНЯ», «ГОЛОС ЗВЕЗД») И «ТАЙНЫЙ САНТА»
  // =========================================================================

  String _todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  /// Проверка, открыта ли сегодня карта ('zodiac' или 'affirmation')
  bool isRitualOpenedToday(String type) {
    final lastDate = getString('ritual_opened_$type');
    return lastDate == _todayKey();
  }

  Future<void> markRitualOpenedToday(String type) async {
    await setString('ritual_opened_$type', _todayKey());
  }

  /// Проверка, показывался ли сегодня ежедневный баннер «Тайного Санты» (1–20 декабря)
  bool isSantaBannerShownToday() {
    final lastDate = getString('santa_banner_last_date');
    return lastDate == _todayKey();
  }

  Future<void> markSantaBannerShownToday() async {
    await setString('santa_banner_last_date', _todayKey());
  }
}
