import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/audio_service.dart';
import 'vk_web_adapter.dart';

class PlatformUserProfile {
  final String platformUserId;
  final String firstName;
  final String? avatarUrl;
  final String provider; // 'vk', 'yandex', 'rustore', 'apple', 'google'

  const PlatformUserProfile({
    required this.platformUserId,
    required this.firstName,
    this.avatarUrl,
    required this.provider,
  });
}

abstract class PlatformService {
  static PlatformService? _instance;

  /// Автоматический выбор адаптера под текущую платформу сборки
  static PlatformService get instance {
    if (_instance != null) return _instance!;
    if (kIsWeb) {
      // В Web по умолчанию подключаем VK Bridge (работает и для ВК, и для ОК)
      _instance = VkWebAdapter();
    } else {
      // Для нативных мобильных сборок (RuStore / Global)
      _instance = MobileFallbackAdapter();
    }
    return _instance!;
  }

  /// Инициализация SDK площадки при старте игры
  Future<void> init();

  /// Получение безопасных отступов (например, под шапку мини-приложения ВК)
  EdgeInsets getPlatformInsets();

  /// Авторизация и получение данных профиля (ID, имя, аватар)
  Future<PlatformUserProfile?> signIn();

  /// Показ рекламы за награду (Rewarded Video) с обязательной паузой музыки
  Future<bool> showRewardedAdWithAudioGuard() async {
    await AudioService().pauseForAd();
    try {
      return await showRewardedAdInternal();
    } finally {
      await AudioService().resumeAfterAd();
    }
  }

  /// Показ межстраничной рекламы (Interstitial) с обязательной паузой музыки
  Future<void> showInterstitialAdWithAudioGuard() async {
    await AudioService().pauseForAd();
    try {
      await showInterstitialAdInternal();
    } finally {
      await AudioService().resumeAfterAd();
    }
  }

  @protected
  Future<bool> showRewardedAdInternal();

  @protected
  Future<void> showInterstitialAdInternal();

  /// Покупка пакета (фото-слоты, «Эстетика Баланса 2027», кристаллы)
  Future<bool> purchaseProduct(String productId);

  /// Выгрузка готовой карты желаний в Сторис с реферальной ссылкой
  Future<bool> shareToStories({
    required Uint8List imageBytes,
    required String referralLink,
  });

  /// Публикация карты на страницу / стену или системный шеринг
  Future<bool> shareToWallOrSystem({
    required Uint8List imageBytes,
    required String messageText,
    required String referralLink,
  });

  /// Открытие окна приглашения друзей (для реферального стикер-пака)
  Future<void> openInviteFriendsBox();

  /// Запрос разрешения на ежедневные уведомления (10:00 и 12:00)
  Future<bool> requestNotificationsPermission();
}

/// Базовый мобильный адаптер-заглушка (переопределяется в rustore_adapter.dart)
class MobileFallbackAdapter extends PlatformService {
  @override
  Future<void> init() async {}

  @override
  EdgeInsets getPlatformInsets() => EdgeInsets.zero;

  @override
  Future<PlatformUserProfile?> signIn() async => null;

  @override
  Future<bool> showRewardedAdInternal() async => true;

  @override
  Future<void> showInterstitialAdInternal() async {}

  @override
  Future<bool> purchaseProduct(String productId) async => true;

  @override
  Future<bool> shareToStories({
    required Uint8List imageBytes,
    required String referralLink,
  }) async => true;

  @override
  Future<bool> shareToWallOrSystem({
    required Uint8List imageBytes,
    required String messageText,
    required String referralLink,
  }) async => true;

  @override
  Future<void> openInviteFriendsBox() async {}

  @override
  Future<bool> requestNotificationsPermission() async => true;
}
