import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'platform_service.dart';

// =========================================================================
// JS-ИНТЕРОП ДЛЯ YANDEX GAMES SDK (web/index.html -> yandex-sdk.js)
// =========================================================================

@JS('YaGames')
external _YaGamesGlobal? get _yaGames;

extension type _YaGamesGlobal(JSObject _) implements JSObject {
  external JSPromise<_YsdkInstance> init();
}

extension type _YsdkInstance(JSObject _) implements JSObject {
  external _YsdkFeatures? get features;
  external _YsdkAdv get adv;
  external JSPromise<_YsdkPlayer> getPlayer([JSAny? options]);
  external JSPromise<_YsdkPayments> getPayments([JSAny? options]);
}

extension type _YsdkFeatures(JSObject _) implements JSObject {
  @JS('LoadingAPI')
  external _YsdkLoadingApi? get loadingApi;
}

extension type _YsdkLoadingApi(JSObject _) implements JSObject {
  external void ready();
}

extension type _YsdkPlayer(JSObject _) implements JSObject {
  external JSString getUniqueID();
  external JSString getName();
  external JSString getPhoto(JSString size);
  external JSString getMode();
}

extension type _YsdkAdv(JSObject _) implements JSObject {
  external void showRewardedVideo(JSAny options);
  external void showFullscreenAdv(JSAny options);
}

extension type _YsdkPayments(JSObject _) implements JSObject {
  external JSPromise<_YsdkPurchase> purchase(JSAny options);
  external JSPromise<JSAny?> consumePurchase(JSString purchaseToken);
}

extension type _YsdkPurchase(JSObject _) implements JSObject {
  external JSString get purchaseToken;
}

// =========================================================================
// РЕАЛИЗАЦИЯ ПЛАТФОРМЕННОГО АДАПТЕРА ДЛЯ ЯНДЕКС ИГР
// =========================================================================

class YandexWebAdapter extends PlatformService {
  _YsdkInstance? _ysdk;
  _YsdkPayments? _payments;
  PlatformUserProfile? _cachedUser;

  @override
  Future<void> init() async {
    final ya = _yaGames;
    if (ya == null) {
      debugPrint('YandexWebAdapter: YaGames SDK не найден в window');
      return;
    }

    try {
      _ysdk = await ya.init().toDart;

      // Обязательный сигнал модерации Яндекс Игр об окончании загрузки экрана
      _ysdk?.features?.loadingApi?.ready();

      // Инициализируем платежный модуль (Яны) и профиль игрока
      await _initPayments();
      await signIn();
    } catch (e) {
      debugPrint('YandexWebAdapter init error: $e');
    }
  }

  Future<void> _initPayments() async {
    final sdk = _ysdk;
    if (sdk == null) return;
    try {
      _payments = await sdk.getPayments({'signed': true}.jsify()).toDart;
    } catch (e) {
      debugPrint('YandexWebAdapter getPayments error: $e');
    }
  }

  @override
  EdgeInsets getPlatformInsets() => EdgeInsets.zero;

  @override
  Future<PlatformUserProfile?> signIn() async {
    if (_cachedUser != null) return _cachedUser;
    final sdk = _ysdk;
    if (sdk == null) return null;

    try {
      final player = await sdk.getPlayer({'scopes': false}.jsify()).toDart;
      final mode = player.getMode().toDart;

      // Если игрок не авторизован в Яндексе (lite-режим), возвращаем null (работает гостевой UUID)
      if (mode == 'lite') return null;

      final String rawName = player.getName().toDart;
      final String photoUrl = player.getPhoto('medium'.toJS).toDart;

      _cachedUser = PlatformUserProfile(
        platformUserId: player.getUniqueID().toDart,
        firstName: rawName.isNotEmpty ? rawName : 'Мечтательница',
        avatarUrl: photoUrl.isNotEmpty ? photoUrl : null,
        provider: 'yandex',
      );
      return _cachedUser;
    } catch (e) {
      debugPrint('YandexWebAdapter signIn error: $e');
      return null;
    }
  }

  @override
  Future<bool> showRewardedAdInternal() async {
    final sdk = _ysdk;
    if (sdk == null)
      return true; // В режиме локальной отладки награда выдается сразу

    final completer = Completer<bool>();
    bool wasRewarded = false;

    final callbacks = {
      'onRewarded': (() {
        wasRewarded = true;
      }).toJS,
      'onClose': (() {
        if (!completer.isCompleted) {
          completer.complete(wasRewarded);
        }
      }).toJS,
      'onError': ((JSAny? err) {
        debugPrint('Yandex Rewarded Ad error: $err');
        if (!completer.isCompleted) {
          completer.complete(false);
        }
      }).toJS,
    }.jsify();

    sdk.adv.showRewardedVideo({'callbacks': callbacks}.jsify()!);
    return completer.future;
  }

  @override
  Future<void> showInterstitialAdInternal() async {
    final sdk = _ysdk;
    if (sdk == null) return;

    final completer = Completer<void>();

    final callbacks = {
      'onClose': ((JSBoolean wasShown) {
        if (!completer.isCompleted) completer.complete();
      }).toJS,
      'onError': ((JSAny? err) {
        debugPrint('Yandex Interstitial Ad error: $err');
        if (!completer.isCompleted) completer.complete();
      }).toJS,
    }.jsify();

    sdk.adv.showFullscreenAdv({'callbacks': callbacks}.jsify()!);
    return completer.future;
  }

  @override
  Future<bool> purchaseProduct(String productId) async {
    if (_payments == null) {
      await _initPayments();
    }
    final pay = _payments;
    if (pay == null) return false;

    try {
      // Открываем окно оплаты Янами в Яндекс Играх
      final purchase = await pay.purchase({'id': productId}.jsify()!).toDart;
      final token = purchase.purchaseToken;

      // Обязательно подтверждаем выдачу внутриигрового пакета
      await pay.consumePurchase(token).toDart;
      return true;
    } catch (e) {
      debugPrint('Yandex purchase [$productId] cancelled or failed: $e');
      return false;
    }
  }

  @override
  Future<bool> shareToStories({
    required Uint8List imageBytes,
    required String referralLink,
  }) async {
    // В контуре Яндекс Игр прямого редактора Сторис нет — сохраняем/открываем через системный шеринг
    return shareToWallOrSystem(
      imageBytes: imageBytes,
      messageText: 'Моя карта желаний 2027 ✨ Собери свою: $referralLink',
      referralLink: referralLink,
    );
  }

  @override
  Future<bool> shareToWallOrSystem({
    required Uint8List imageBytes,
    required String messageText,
    required String referralLink,
  }) async {
    // Копирование ссылки или вызов Web Share API браузера
    return true;
  }

  @override
  Future<void> openInviteFriendsBox() async {
    // В Яндекс Играх приглашение идет через копирование реферальной ссылки
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    // В Яндекс Играх пуш-уведомления управляются самой платформой
    return false;
  }
}
