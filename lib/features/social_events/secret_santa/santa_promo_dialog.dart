import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/season/season_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/safe_asset_image.dart';
import '../../../services/audio_service.dart';
import 'santa_send_sheet.dart';

class SantaPromoDialog extends StatelessWidget {
  const SantaPromoDialog({super.key});

  String _formatRemainingTime(Duration duration) {
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    if (days > 0) {
      return '$days дн. $hours ч.';
    }
    final minutes = duration.inMinutes % 60;
    return '$hours ч. $minutes мин.';
  }

  @override
  Widget build(BuildContext context) {
    final phase = SeasonManager().getSecretSantaPhase();
    final bool isActivePhase = phase == SecretSantaPhase.active;
    final remaining = SeasonManager().getRemainingSantaDuration();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppTheme.creamBackground,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppTheme.matteGold, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Плашка статуса акции и обратный отсчет
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isActivePhase
                        ? AppTheme.nyEmerald
                        : AppTheme.matteGold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.matteGold.withValues(alpha: 0.6),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isActivePhase
                          ? '🎁 ПОЧТА ОТКРЫТА • ОСТАЛОСЬ ${_formatRemainingTime(remaining)}'
                          : '✨ СТАРТ ЧЕРЕЗ ${_formatRemainingTime(remaining)}',
                      maxLines: 1,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isActivePhase
                                ? Colors.white
                                : AppTheme.deepGold,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Иллюстрация праздничного конверта Санты
                const SafeAssetImage(
                  'assets/images/stickers/santa_envelope.webp',
                  width: 112,
                  height: 112,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 12),

                // Заголовок
                Text(
                  isActivePhase
                      ? 'Тайный Санта желаний ждет!'
                      : 'Скоро откроется почта Тайного Санты',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 21,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),

                // Описание механики
                Text(
                  isActivePhase
                      ? 'С 15 по 20 декабря ты можешь выбрать одно желание со своей доски и отправить красивый тайный намек на подарок близкому человеку. Когда он откроет открытку — ты получишь +100 энергии и редкую рамку!'
                      : 'С 15 по 20 декабря в игре заработает волшебная почта. Подготовь на своей доске стикер с желанным подарком, чтобы в один клик намекнуть о нем парню или подруге ✨',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                        height: 1.4,
                        color: AppTheme.darkEspresso.withValues(alpha: 0.88),
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),

                // Главная кнопка действия
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () async {
                      await AudioService().playSfx('sfx/sfx_merge.mp3');
                      if (!context.mounted) return;
                      Navigator.of(context).pop();

                      if (isActivePhase) {
                        // Сразу открываем окно отправки намека (15–20 декабря)
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => const SantaSendSheet(),
                        );
                      } else {
                        // Переводим на карту желаний для подготовки подарка (1–14 декабря)
                        context.go('/board');
                      }
                    },
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        isActivePhase
                            ? 'Отправить намек на подарок 🎁'
                            : 'Подготовить желание на доске ✨',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Кнопка закрытия
                TextButton(
                  onPressed: () async {
                    await AudioService().playSfx('sfx/sfx_tap.mp3');
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    isActivePhase ? 'Напомнить позже' : 'Буду ждать 🎄',
                    maxLines: 1,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.deepGold,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
