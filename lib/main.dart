import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'platform_adapters/platform_service.dart';
import 'services/ad_lifecycle_observer.dart';
import 'services/audio_service.dart';
import 'services/backend_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

void main() async {
  // 1. Гарантируем инициализацию нативных биндингов Flutter
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Блокируем строго портретную ориентацию экрана
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // 3. Включаем полноэкранный режим Edge-to-Edge под вырезы iPhone 13–17 и Android
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // 4. Инициализация локального хранилища, бэкенда, звука и пуш-уведомлений (10:00 / 12:00)
  await StorageService().init();

  await BackendService().init();
  await AudioService().init();
  await NotificationService().init();

  // 5. Инициализация SDK текущей площадки (VK Bridge / Yandex Games / RuStore / Global)
  await PlatformService.instance.init();

  // 6. Фоновая синхронизация профиля и проверка входящих наград «Тайного Санты»
  final platformUser = await PlatformService.instance.signIn();
  await BackendService().syncPlayerProfile(platformProfile: platformUser);
  await BackendService().claimPendingSantaRewards();

  // 7. Запуск глобального наблюдателя жизненного цикла (пауза звука при рекламе и сворачивании)
  AdLifecycleObserver().startObserving();

  runApp(const ProviderScope(child: WishSecretApp()));
}
