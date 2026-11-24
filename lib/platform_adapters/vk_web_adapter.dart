import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'platform_service.dart';

// =========================================================================
// JS-ИНТЕРОП ДЛЯ VK BRIDGE (VK MINI APPS И ОДНОКЛАССНИКИ)
// =========================================================================

@JS('vkBridge')
external _VkBridgeJS? get _vkBridge;

extension type _VkBridgeJS(JSObject _) implements JSObject {
  external JSPromise<JSAny?> send(JSString method, [JSAny? params]);
}

class VkWebAdapter extends PlatformService {
  EdgeInsets _insets = EdgeInsets.zero;
  PlatformUserProfile? _cachedUser;

  /// Вспомогательный вызов методов VK Bridge из Dart
  Future<Map<String, dynamic>> _sendBridge(
    String method, [
    Map<String, dynamic>? params,
  ]) async {
    final bridge = _vkBridge;
    if (bridge == null) return {};

    try {
      final jsParams = params?.jsify();
      final result = await bridge.send(method.toJS, jsParams).toDart;
      if (result == null) return {};
      final dartObj = result.dartify();
      if (dartObj is Map) {
        return Map<String, dynamic>.from(dartObj);
      }
      return {};
    } catch (e) {
      debugPrint('VK Bridge [$method] error: $e');
      return {};
    }
  }

  @override
  Future<void> init() async {
    // 1. Обязательная инициализация мини-приложения ВКонтакте
    await _sendBridge('VKWebAppInit');

    // 2. Получаем безопасные отступы под верхнюю шторку клиента ВК
    final insetsData = await _sendBridge('VKWebAppGetInsets');
    if (insetsData.containsKey('top')) {
      final double top = (insetsData['top'] as num?)?.toDouble() ?? 0.0;
      final double bottom = (insetsData['bottom'] as num?)?.toDouble() ?? 0.0;
      _insets = EdgeInsets.only(top: top, bottom: bottom);
    }

    // 3. Сразу подтягиваем профиль игрока (бесшовный авто-вход без пароля)
    await signIn();
  }

  @override
  EdgeInsets getPlatformInsets() => _insets;

  @override
  Future<PlatformUserProfile?> signIn() async {
    if (_cachedUser != null) return _cachedUser;

    final userInfo = await _sendBridge('VKWebAppGetUserInfo');
    if (userInfo.containsKey('id')) {
      _cachedUser = PlatformUserProfile(
        platformUserId: userInfo['id'].toString(),
        firstName: (userInfo['first_name'] as String?) ?? 'Мечтательница',
        avatarUrl: userInfo['photo_200'] as String?,
        provider: 'vk',
      );
      return _cachedUser;
    }
    return null;
  }

  @override
  Future<bool> showRewardedAdInternal() async {
    final res = await _sendBridge('VKWebAppShowNativeAds', {
      'ad_format': 'reward',
    });
    return res['result'] == true;
  }

  @override
  Future<void> showInterstitialAdInternal() async {
    await _sendBridge('VKWebAppShowNativeAds', {'ad_format': 'interstitial'});
  }

  @override
  Future<bool> purchaseProduct(String productId) async {
    // Открытие окна оплаты голосами ВК (обрабатывается бэкендом по коллбэку ВК)
    final res = await _sendBridge('VKWebAppShowOrderBox', {
      'type': 'item',
      'item': productId,
    });
    return res['success'] == true;
  }

  @override
  Future<bool> shareToStories({
    required Uint8List imageBytes,
    required String referralLink,
  }) async {
    // Кодируем картинку карты желаний (9:16) в Base64 для редактора сторис ВК
    final String base64Image =
        'data:image/png;base64,${base64Encode(imageBytes)}';

    final res = await _sendBridge('VKWebAppShowStoryBox', {
      'background_type': 'image',
      'blob': base64Image,
      'attachment': {
        'text': 'open', // Кнопка «Открыть» в сторис
        'type': 'url',
        'url': referralLink,
      },
    });
    return res['result'] == true;
  }

  @override
  Future<bool> shareToWallOrSystem({
    required Uint8List imageBytes,
    required String messageText,
    required String referralLink,
  }) async {
    // Отправка ссылки и описания в диалоги/на стену через стандартное окно ВК
    final res = await _sendBridge('VKWebAppShare', {'link': referralLink});
    return res.isNotEmpty;
  }

  @override
  Future<void> openInviteFriendsBox() async {
    // Системное окно приглашения подруг из списка друзей ВК
    await _sendBridge('VKWebAppShowInviteBox');
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    // Запрос права на отправку уведомлений от мини-приложения (в 10:00 и 12:00)
    final res = await _sendBridge('VKWebAppAllowNotifications');
    return res['result'] == true;
  }
}
