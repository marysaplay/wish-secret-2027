import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/season/season_manager.dart';
import '../../../core/widgets/safe_asset_image.dart';
import '../../../services/audio_service.dart';
import '../../../services/backend_service.dart';
import '../../../services/storage_service.dart';
import 'santa_promo_dialog.dart';

class SantaScheduler {
  SantaScheduler._();

  static const Map<String, (String title, String asset)> _giftCatalog = {
    'lov_perfume': ('Любимый парфюм', AppAssets.stLovPerfume),
    'prem_spa_weekend': ('Выходные в спа-отеле', AppAssets.stPremSpaWeekend),
    'prem_shopping_bags': ('Шопинг мечты', AppAssets.stPremShoppingBags),
    'trv_passport': ('Билеты в путешествие', AppAssets.stTrvPassport),
    'lov_rings': ('Изящное украшение', AppAssets.stLovRings),
    'fin_bag': ('Сумка мечты', AppAssets.stFinBag),
    'hom_candle': ('Уют для дома и свечи', AppAssets.stHomCandle),
  };

  /// Возвращает текущую фазу акции (none / teaser 1–14 дек / active 15–20 дек)
  static SecretSantaPhase getCurrentPhase([DateTime? now]) {
    return SeasonManager().getSecretSantaPhase(now);
  }

  /// Проверяет и запускает ежедневный баннер Санты при входе в игру (1 раз в сутки)
  static Future<void> tryShowDailyPromoOnEntry(BuildContext context) async {
    final season = SeasonManager();
    if (!season.shouldShowSantaEntryPopup()) return;

    await StorageService().markSantaBannerShownToday();
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const SantaPromoDialog(),
    );
  }

  /// Обрабатывает переход получателя по секретной ссылке «Тайного Санты»
  static Future<void> handleIncomingSantaLink({
    required BuildContext context,
    required String senderUuid,
    required String giftItemId,
    bool isForHim = true,
  }) async {
    final storage = StorageService();
    final String openedKey = 'santa_opened_${senderUuid}_$giftItemId';

    // Подтверждаем открытие на сервере, чтобы отправитель получил +100 энергии и рамку
    if (!storage.getBool(openedKey)) {
      await storage.setBool(openedKey, true);
      await BackendService().confirmSantaCardOpened(senderUuid);
    }

    if (!context.mounted) return;

    final giftInfo = _giftCatalog[giftItemId] ??
        ('Волшебный подарок мечты', AppAssets.stNyGiftBox);

    await AudioService().playSfx('sfx/sfx_merge.mp3');
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: AppColors.nyEmeraldGradient,
              border: Border.all(color: AppColors.matteGold, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'ПОЧТА ТАЙНОГО САНТЫ 2027',
                      maxLines: 1,
                      style: TextStyle(
                        color: AppColors.champagne,
                        fontSize: 11,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.1),
                      border: Border.all(
                        color: AppColors.matteGold,
                        width: 1.2,
                      ),
                    ),
                    child: SafeAssetImage(
                      giftInfo.$2,
                      width: 92,
                      height: 92,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    giftInfo.$1,
                    style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontSize: 21,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isForHim
                        ? 'Твой Тайный Санта оставил эту подсказку о том, что заставит её глаза сиять в 2027 году ✨'
                        : 'Маленький новогодний намёк от близкого человека, чтобы выбор подарка стал лёгким и волшебным 🎄',
                    style: TextStyle(
                      color: AppColors.creamBackground.withValues(alpha: 0.92),
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        await AudioService().playSfx('sfx/sfx_tap.mp3');
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.matteGold,
                        foregroundColor: AppColors.darkEspresso,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Отправить лучик удачи ✨',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkEspresso,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
