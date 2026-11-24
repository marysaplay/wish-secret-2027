import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/daily_card/presentation/daily_ritual_modal.dart';
import '../../features/export_studio/presentation/export_preview_screen.dart';
import '../../features/home_menu/presentation/home_menu_screen.dart';
import '../../features/merge_game/presentation/merge_screen.dart';
import '../../features/shop/presentation/shop_screen.dart';
import '../../features/social_events/referral_pack/referral_pack_sheet.dart';
import '../../features/vision_board/models/board_snapshot_data.dart';
import '../../features/vision_board/presentation/vision_board_screen.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    routes: [
      // 1. Главное меню (Стартовый экран) или прямой переход по диплинку Санты/реферала
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) {
          final params = state.uri.queryParameters;
          final String? santaGiftId =
              params['santaItem'] ?? params['santaGift'];
          final String? refUserId = params['refId'] ?? params['ref'];
          final int? initialRitualTab = int.tryParse(params['ritualTab'] ?? '');

          if (santaGiftId != null ||
              refUserId != null ||
              initialRitualTab != null) {
            return VisionBoardScreen(
              autoOpenRitualTab: initialRitualTab,
              incomingSantaGiftId: santaGiftId,
              incomingRefUserId: refUserId,
            );
          }
          return const HomeMenuScreen();
        },
      ),

      // 2. Экран А: Интерактивная карта желаний (Витрина)
      GoRoute(
        path: '/board',
        name: 'board',
        builder: (context, state) {
          final params = state.uri.queryParameters;

          // Параметр открытия вкладки ритуалов из пушей (0 = Карта дня 12:00, 1 = Голос Звезд 10:00)
          final int? initialRitualTab = int.tryParse(params['ritualTab'] ?? '');

          // Диплинки «Тайного Санты» и реферальной программы
          final String? santaGiftId =
              params['santaItem'] ?? params['santaGift'];
          final String? refUserId = params['refId'] ?? params['ref'];

          return VisionBoardScreen(
            autoOpenRitualTab: initialRitualTab,
            incomingSantaGiftId: santaGiftId,
            incomingRefUserId: refUserId,
          );
        },
      ),

      // 3. Экран Б: Поле слияния «Мастерская Вселенной» (Сетка 7×9)
      GoRoute(
        path: '/merge',
        name: 'merge',
        builder: (context, state) => const MergeScreen(),
      ),

      // 4. Экран магазина («Эстетик-бутик»)
      GoRoute(
        path: '/shop',
        name: 'shop',
        builder: (context, state) => const ShopScreen(),
      ),

      // 5. Студия экспорта и шеринга (кнопка «Камера»)
      GoRoute(
        path: '/export',
        name: 'export',
        builder: (context, state) => ExportPreviewScreen(
          snapshot: state.extra as BoardSnapshotData?,
        ),
      ),
    ],
  );

  /// Открывает объединенное окно ежедневных ритуалов поверх текущего экрана:
  /// initialTab = 0 -> «Карта дня» (Аффирмации, 12:00)
  /// initialTab = 1 -> «Голос Звезд» (Знак зодиака, 10:00)
  static void openDailyRitual({required int initialTab}) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DailyRitualModal(initialTabIndex: initialTab),
    );
  }

  /// Открывает окно реферального стикер-пака «Магия круга»
  static void openReferralPack() {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ReferralPackSheet(),
    );
  }
}
