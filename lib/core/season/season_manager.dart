import '../../services/storage_service.dart';

enum GameSeason {
  newYear2027, // Новогодний сезон (до 14.01.2027 23:59:59)
  classic, // Базовый зимне-весенний сезон «Время для себя» (с 15.01.2027)
}

enum SecretSantaPhase {
  none, // Акция неактивна
  teaser, // 1–14 декабря: ежедневный анонс и прогрев
  active, // 15–20 декабря: открыта отправка намеков на подарок
}

class SeasonManager {
  static final SeasonManager _instance = SeasonManager._internal();
  factory SeasonManager() => _instance;
  SeasonManager._internal();

  // Точная дата завершения новогоднего сезона (14 января 2027, 23:59:59)
  static final DateTime _newYearEndDate = DateTime(2027, 1, 14, 23, 59, 59);

  // Даты акции «Тайный Санта желаний»
  static final DateTime _santaTeaserStart = DateTime(2026, 12, 1, 0, 0, 0);
  static final DateTime _santaActiveStart = DateTime(2026, 12, 15, 0, 0, 0);
  static final DateTime _santaActiveEnd = DateTime(2026, 12, 20, 23, 59, 59);

  /// Определяет, активен ли сейчас новогодний режим
  bool isNewYearActive([DateTime? customDate]) {
    // Возможность принудительного переключения через Remote Config
    final remoteOverride = StorageService().getString('remote_season_override');
    if (remoteOverride == 'new_year') return true;
    if (remoteOverride == 'classic') return false;

    final now = customDate ?? DateTime.now();
    return now.isBefore(_newYearEndDate) ||
        now.isAtSameMomentAs(_newYearEndDate);
  }

  /// Возвращает текущий активный сезон
  GameSeason get currentSeason =>
      isNewYearActive() ? GameSeason.newYear2027 : GameSeason.classic;

  /// Определяет текущую фазу акции «Тайный Санта желаний» (прогрев 1–14 дек / отправка 15–20 дек)
  SecretSantaPhase getSecretSantaPhase([DateTime? customDate]) {
    // Возможность принудительного переключения фазы для тестирования ('teaser' / 'active' / 'none')
    final santaOverride = StorageService().getString('remote_santa_override');
    if (santaOverride == 'teaser') return SecretSantaPhase.teaser;
    if (santaOverride == 'active') return SecretSantaPhase.active;
    if (santaOverride == 'none') return SecretSantaPhase.none;

    final now = customDate ?? DateTime.now();

    if ((now.isAfter(_santaTeaserStart) ||
            now.isAtSameMomentAs(_santaTeaserStart)) &&
        now.isBefore(_santaActiveStart)) {
      return SecretSantaPhase.teaser;
    }
    if ((now.isAfter(_santaActiveStart) ||
            now.isAtSameMomentAs(_santaActiveStart)) &&
        (now.isBefore(_santaActiveEnd) ||
            now.isAtSameMomentAs(_santaActiveEnd))) {
      return SecretSantaPhase.active;
    }
    return SecretSantaPhase.none;
  }

  /// Проверяет, нужно ли показать игроку ежедневный баннер Санты при входе в игру
  bool shouldShowSantaEntryPopup() {
    final phase = getSecretSantaPhase();
    if (phase == SecretSantaPhase.none) return false;
    return !StorageService().isSantaBannerShownToday();
  }

  /// Сколько времени осталось до старта или конца акции «Тайный Санта» (для таймера)
  Duration getRemainingSantaDuration() {
    final now = DateTime.now();
    if (now.isBefore(_santaActiveStart)) {
      return _santaActiveStart.difference(now);
    }
    if (now.isBefore(_santaActiveEnd)) {
      return _santaActiveEnd.difference(now);
    }
    return Duration.zero;
  }
}
