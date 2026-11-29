import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'core/layout/responsive_wrapper.dart';
import 'core/router/app_router.dart';
import 'core/season/season_manager.dart';
import 'core/theme/app_theme.dart';
import 'features/social_events/secret_santa/santa_scheduler.dart';
import 'services/ad_lifecycle_observer.dart';
import 'services/audio_service.dart';
import 'services/backend_service.dart';

class WishSecretApp extends StatefulWidget {
  const WishSecretApp({super.key});

  @override
  State<WishSecretApp> createState() => _WishSecretAppState();
}

class _WishSecretAppState extends State<WishSecretApp> {
  @override
  void initState() {
    super.initState();

    // После первой отрисовки проверяем входящие диплинки (Рефералы / Тайный Санта)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleInitialDeepLinkParams();
    });
  }

  @override
  void dispose() {
    AdLifecycleObserver().stopObserving();
    super.dispose();
  }

  /// Разбор параметров из URL при запуске мини-приложения ВК / диплинка
  Future<void> _handleInitialDeepLinkParams() async {
    final uri = Uri.base;
    // В VK Mini Apps параметры часто передаются во фрагменте URL (#refId=...&santaItem=...)
    final fragmentParams = uri.fragment.isNotEmpty
        ? Uri.splitQueryString(uri.fragment)
        : <String, String>{};

    final String? refId =
        uri.queryParameters['refId'] ?? fragmentParams['refId'];
    final String? santaItem =
        uri.queryParameters['santaItem'] ?? fragmentParams['santaItem'];
    final String? toHimStr =
        uri.queryParameters['toHim'] ?? fragmentParams['toHim'];

    // 1. Регистрируем реферальный переход подруги
    if (refId != null && refId.isNotEmpty) {
      await BackendService().registerReferralEntry(refId);
    }

    // 2. Если открыта секретная ссылка «Тайного Санты» — показываем конверт с подарком
    if (santaItem != null &&
        santaItem.isNotEmpty &&
        refId != null &&
        refId.isNotEmpty) {
      final context = AppRouter.rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        await SantaScheduler.handleIncomingSantaLink(
          context: context,
          senderUuid: refId,
          giftItemId: santaItem,
          isForHim: toHimStr != 'false',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Проверяем активный сезон (Новогодний до 14.01.2027 или Базовый)
    final bool isNewYearSeason = SeasonManager().isNewYearActive();

    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'Секрет Желаний: Твоя карта желаний 2027',
          debugShowCheckedModeBanner: false,

          // Поддержка прокрутки мышью и тачпадом на ПК во всех списках и каруселях
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
            },
          ),

          // Подключаем локализации для барабана выбора даты рождения и форматирования дат
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ru', 'RU'), Locale('en', 'US')],
          locale: const Locale('ru', 'RU'),

          // Тема в стиле «Тихая роскошь» (адаптируется под новогодний или базовый сезон)
          theme: AppTheme.buildTheme(isNewYear: isNewYearSeason),

          // Маршрутизатор GoRouter
          routerConfig: AppRouter.router,

          builder: (context, widget) {
            final mediaQuery = MediaQuery.of(context);

            // Защищаем вёрстку от поломки при крупном системном шрифте
            final clampedScaler = mediaQuery.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.15,
            );

            // Защита от обрезания нижней панели в мобильном Safari на iPhone
            final bool isIOSSafari =
                kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
            final double safeBottom = isIOSSafari
                ? (mediaQuery.padding.bottom < 16.0
                    ? 16.0
                    : mediaQuery.padding.bottom)
                : mediaQuery.padding.bottom;

            return Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => AudioService().onUserInteraction(),
              child: MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: clampedScaler,
                  padding: mediaQuery.padding.copyWith(bottom: safeBottom),
                  viewPadding: mediaQuery.viewPadding.copyWith(
                    bottom: safeBottom,
                  ),
                ),
                child: ResponsiveWrapper(
                  maxGameWidth: 500.0,
                  child: widget ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
