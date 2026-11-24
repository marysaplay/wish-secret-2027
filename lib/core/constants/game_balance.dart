class GameBalance {
  GameBalance._();

  // =========================================================================
  // 1. ЭНЕРГИЯ И БАЗОВЫЕ РЕСУРСЫ
  // =========================================================================
  static const int maxEnergyLimit = 100; // Базовый кап энергии
  static const int energyRegenSeconds = 120; // +1 ед. энергии каждые 2 минуты
  static const int generatorTapCost = 1; // Стоимость 1 клика по генератору

  static const int initialEnergy = 100;
  static const int initialStardust = 50;
  static const int initialCrystals = 10;

  // =========================================================================
  // 2. ПОЛЕ СЛИЯНИЯ «МАСТЕРСКАЯ ВСЕЛЕННОЙ» (7×9)
  // =========================================================================
  static const int mergeGridCols = 7;
  static const int mergeGridRows = 9;
  static const int maxMergeItemLevel = 6;

  // Механика «Пузырей» (дубликаты при слиянии предметов 5+ уровня)
  static const int bubbleMinLevel = 5;
  static const double bubbleSpawnChance = 0.25; // Шанс 25%
  static const int bubbleLifetimeSeconds = 60; // Время жизни пузыря — 60 сек
  static const int bubbleUnlockCrystalsCost =
      15; // Альтернативный выкуп за кристаллы

  // =========================================================================
  // 3. НАГРАДЫ ЗА ЕЖЕДНЕВНЫЕ РИТУАЛЫ И ОНБОРДИНГ
  // =========================================================================
  static const int birthDateBonusEnergy =
      50; // +50 энергии за ввод даты рождения
  static const int dailyAffirmationEnergy = 15; // +15 энергии за «Карту дня»
  static const int vkBindBonusEnergy = 100; // +100 энергии за привязку VK ID
  static const int firstShareBonusEnergy =
      50; // +50 энергии за первый репост доски

  // =========================================================================
  // 4. СОЦИАЛЬНЫЕ АКЦИИ («ТАЙНЫЙ САНТА» И «МАГИЯ КРУГА»)
  // =========================================================================
  static const int santaFirstSendEnergy = 30; // +30 энергии за отправку намека
  static const int santaOpenedByFriendEnergy =
      100; // +100 энергии, когда друг открыл открытку

  static const int refTier1Friends = 1; // «Розовый бриллиант»
  static const int refTier1Energy = 50;

  static const int refTier2Friends = 2; // «Билет в бизнес-класс»
  static const int refTier2Energy = 100;

  static const int refTier3Friends = 3; // «Ключи от виллы у океана» + фон
  static const int refTier3Energy = 150;

  // =========================================================================
  // 5. ЛИМИТЫ ЛИЧНЫХ ФОТОГРАФИЙ (FREEMIUM)
  // =========================================================================
  static const int freePhotoSlots = 3; // Бесплатно до 3 своих фото
  static const int freeRedesignAttempts = 2; // Бесплатно 2 переделки композиции

  // Пакет «Вдохновение» (99 ₽)
  static const String skuPhotoPack99 = 'photo_pack_99';
  static const int pricePhotoPack99Rub = 99;
  static const int slotsPhotoPack99 = 7;
  static const int redesignsPhotoPack99 = 3;
  static const int energyPhotoPack99 = 100;

  // Пакет «Архитектор 2027» (249 ₽ — Хит, убирает водяной знак)
  static const String skuPhotoPack249 = 'photo_pack_249';
  static const int pricePhotoPack249Rub = 249;
  static const int slotsPhotoPack249 = 15;
  static const int redesignsPhotoPack249 = 10;
  static const int energyPhotoPack249 = 150;

  // Безлимит «Творец» (499 ₽)
  static const String skuPhotoPack499 = 'photo_pack_499';
  static const int pricePhotoPack499Rub = 499;
  static const int slotsPhotoPack499 = 999;
  static const int redesignsPhotoPack499 = 999999;
  static const int energyPhotoPack499 = 300;

  // =========================================================================
  // 6. ПРЕМИУМ-НАБОРЫ И СЕЗОННЫЙ ПРОПУСК
  // =========================================================================
  // Коллекционный премиум-сет «Эстетика Баланса 2027» (399 ₽)
  static const String skuPremiumBalance399 = 'pack_premium_balance_399';
  static const int pricePremiumBalanceRub = 399;
  static const int premiumBalanceBonusSlots = 2; // +2 слота под личные фото
  static const int premiumBalanceBonusEnergy = 250; // +250 энергии

  // Новогодний сезонный пропуск на 21 день (599 ₽, до 14.01.2027)
  static const String skuNySeasonPass599 = 'ny_season_pass_599';
  static const int priceNySeasonPassRub = 599;
  static const int nySeasonPassInstantCrystals = 120;

  // Стартовый пак «Исполнение мечты 2027» (99 ₽)
  static const String skuStarterPack99 = 'starter_pack_99';
  static const int priceStarterPackRub = 99;

  // =========================================================================
  // 7. РЕКЛАМА (REWARDED И МЯГКИЙ INTERSTITIAL)
  // =========================================================================
  static const int adRewardEnergyAmount = 30; // +30 энергии за просмотр ролика
  static const int adRewardCrystalsAmount =
      5; // +5 кристаллов за просмотр ролика
  static const int interstitialMinIntervalSec =
      240; // Не чаще 1 раза в 4 минуты
}
