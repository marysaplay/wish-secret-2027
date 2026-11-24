import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/notification_service.dart';
import 'platform_service.dart';

class RuStoreAdapter extends PlatformService {
  @override
  Future<void> init() async {
    // Точка инициализации RuStore Pay SDK и РСЯ при подключении боевых ID из консоли
    debugPrint('RuStoreAdapter initialized');
  }

  @override
  EdgeInsets getPlatformInsets() => EdgeInsets.zero;

  @override
  Future<PlatformUserProfile?> signIn() async {
    // Гостевой профиль (привязка VK ID подключается при указании ClientID в AndroidManifest)
    return null;
  }

  @override
  Future<bool> showRewardedAdInternal() async {
    // Возвращает true в режиме разработки (после вставки ID блока РСЯ подключается показ видео)
    return true;
  }

  @override
  Future<void> showInterstitialAdInternal() async {}

  @override
  Future<bool> purchaseProduct(String productId) async {
    // Тестовое подтверждение покупки до подключения боевого consoleApplicationId RuStore
    debugPrint('RuStore purchase requested: $productId');
    return true;
  }

  @override
  Future<bool> shareToStories({
    required Uint8List imageBytes,
    required String referralLink,
  }) async {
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
    try {
      if (imageBytes.isNotEmpty) {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/wish_secret_2027_share.png');
        await file.writeAsBytes(imageBytes);

        await Share.shareXFiles(
          [XFile(file.path)],
          text: '$messageText\n$referralLink',
        );
      } else {
        await Share.share('$messageText\n$referralLink');
      }
      return true;
    } catch (e) {
      debugPrint('RuStore share error: $e');
      return false;
    }
  }

  @override
  Future<void> openInviteFriendsBox() async {
    await Share.share(
      'Собираю свою карту желаний на 2027 год в игре «Секрет Желаний» ✨ Присоединяйся!',
    );
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    return NotificationService().requestPermissions();
  }
}
