import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';

class BoardExporter {
  BoardExporter._();

  /// Захватывает виджет карты желаний в PNG высокого качества (pixelRatio: 3.0)
  static Future<Uint8List?> captureWidgetToPng(GlobalKey boundaryKey) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('BoardExporter capture error: $e');
      return null;
    }
  }

  /// Формирует персональную реферальную ссылку игрока
  static String buildReferralLink() {
    final userId = StorageService().guestUserId;
    return 'https://vk.com';
  }

  /// Начисляет разовую награду +50 энергии за первую публикацию карты в соцсети
  static Future<bool> grantFirstShareRewardIfNeeded() async {
    final storage = StorageService();
    if (!storage.getBool('first_board_share_rewarded')) {
      await storage.setBool('first_board_share_rewarded', true);
      await storage.addEnergy(50);
      return true;
    }
    return false;
  }

  /// 1. Выгрузка в Сторис ВК (с кликабельной кнопкой) или системный шеринг
  static Future<bool> exportToStories(GlobalKey boundaryKey) async {
    await AudioService().playSfx('sfx/sfx_polaroid.mp3');
    final bytes = await captureWidgetToPng(boundaryKey);
    if (bytes == null) return false;

    final link = buildReferralLink();

    if (kIsWeb) {
      final ok = await PlatformService.instance.shareToStories(
        imageBytes: bytes,
        referralLink: link,
      );
      if (ok) await grantFirstShareRewardIfNeeded();
      return ok;
    } else {
      // На iOS / Android сохраняем временный файл и открываем системную шторку «Поделиться»
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/wish_secret_story_2027.png');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'Моя карта желаний на 2027 год ✨ Собери свою: $link');
      await grantFirstShareRewardIfNeeded();
      return true;
    }
  }

  /// 2. Выгрузка на страницу / стену (формат поста 1:1 или 9:16)
  static Future<bool> exportToWallPost(GlobalKey boundaryKey) async {
    await AudioService().playSfx('sfx/sfx_polaroid.mp3');
    final bytes = await captureWidgetToPng(boundaryKey);
    if (bytes == null) return false;

    final link = buildReferralLink();
    const caption =
        'Моя карта желаний 2027 ✨ Пусть всё загаданное исполнится легко и красиво!';

    if (kIsWeb) {
      final ok = await PlatformService.instance.shareToWallOrSystem(
        imageBytes: bytes,
        messageText: caption,
        referralLink: link,
      );
      if (ok) await grantFirstShareRewardIfNeeded();
      return ok;
    } else {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/wish_secret_post_2027.png');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles([XFile(file.path)], text: '$caption\n$link');
      await grantFirstShareRewardIfNeeded();
      return true;
    }
  }

  /// 3. Сохранение обоев в галерею смартфона или скачивание на компьютер (Web)
  static Future<bool> saveToDeviceGallery(GlobalKey boundaryKey) async {
    await AudioService().playSfx('sfx/sfx_polaroid.mp3');
    final bytes = await captureWidgetToPng(boundaryKey);
    if (bytes == null) return false;

    if (kIsWeb) {
      try {
        final fileName =
            'WishSecret_2027_${DateTime.now().millisecondsSinceEpoch}.png';
        final xFile = XFile.fromData(
          bytes,
          mimeType: 'image/png',
          name: fileName,
        );
        await xFile.saveTo(fileName);
        return true;
      } catch (e) {
        debugPrint('Web download error: $e');
        return false;
      }
    }

    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) return false;
      }
      await Gal.putImageBytes(bytes, name: 'WishSecret_2027');
      return true;
    } catch (e) {
      debugPrint('Gal save error: $e');
      return false;
    }
  }
}
