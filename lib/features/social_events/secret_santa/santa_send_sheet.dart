import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/safe_asset_image.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';

class SantaGiftOption {
  final String id;
  final String title;
  final String assetPath;

  const SantaGiftOption({
    required this.id,
    required this.title,
    required this.assetPath,
  });
}

class SantaSendSheet extends StatefulWidget {
  const SantaSendSheet({super.key});

  @override
  State<SantaSendSheet> createState() => _SantaSendSheetState();
}

class _SantaSendSheetState extends State<SantaSendSheet> {
  // Список стикеров-подарков, доступных для отправки намека
  static const List<SantaGiftOption> _giftOptions = [
    SantaGiftOption(
      id: 'lov_perfume',
      title: 'Любимый парфюм',
      assetPath: 'assets/images/stickers/lov_perfume.webp',
    ),
    SantaGiftOption(
      id: 'prem_spa_weekend',
      title: 'Выходные в спа-отеле',
      assetPath: 'assets/images/stickers/prem_spa_weekend.webp',
    ),
    SantaGiftOption(
      id: 'prem_shopping_bags',
      title: 'Шопинг мечты',
      assetPath: 'assets/images/stickers/prem_shopping_bags.webp',
    ),
    SantaGiftOption(
      id: 'trv_passport',
      title: 'Билеты в путешествие',
      assetPath: 'assets/images/stickers/trv_passport.webp',
    ),
    SantaGiftOption(
      id: 'lov_rings',
      title: 'Изящное украшение',
      assetPath: 'assets/images/stickers/lov_rings.webp',
    ),
    SantaGiftOption(
      id: 'fin_bag',
      title: 'Сумка мечты',
      assetPath: 'assets/images/stickers/fin_bag.webp',
    ),
    SantaGiftOption(
      id: 'hom_candle',
      title: 'Уют для дома и свечи',
      assetPath: 'assets/images/stickers/hom_candle.webp',
    ),
  ];

  int _selectedGiftIndex = 0;
  bool _isForHim = true; // true = Парню / Мужу, false = Подруге / Сестре
  bool _isSending = false;

  String get _previewCardText {
    if (_isForHim) {
      return 'Твой Тайный Санта оставил секретную подсказку о том, что заставит ее глаза сиять в 2027 году ✨';
    }
    return 'Маленький новогодний намек от Тайного Санты, чтобы выбор подарка стал легким и волшебным 🎄';
  }

  Future<void> _sendHintLink() async {
    if (_isSending) return;
    setState(() => _isSending = true);
    await AudioService().playSfx('sfx/sfx_polaroid.mp3');

    try {
      final storage = StorageService();
      final selectedGift = _giftOptions[_selectedGiftIndex];
      final userId = storage.guestUserId;

      // Формируем корректный диплинк с параметрами отправителя и выбранного подарка
      final String link = 'https://vk.com{selectedGift.id}&toHim=$_isForHim';
      final String fullMessage =
          '$_previewCardText\nНажми, чтобы открыть конверт: $link';

      bool shared = await PlatformService.instance.shareToWallOrSystem(
        imageBytes: Uint8List(0),
        messageText: fullMessage,
        referralLink: link,
      );

      // Запасной вариант для десктопного браузера: копируем готовую открытку в буфер обмена
      bool copiedToClipboard = false;
      if (!shared) {
        await Clipboard.setData(ClipboardData(text: fullMessage));
        shared = true;
        copiedToClipboard = true;
      }

      // Начисляем разовый бонус за первую отправку намека (+30 энергии)
      bool gotFirstBonus = false;
      if (shared && !storage.getBool('santa_first_send_rewarded')) {
        await storage.setBool('santa_first_send_rewarded', true);
        await storage.addEnergy(30);
        gotFirstBonus = true;
      }

      if (!mounted) return;
      Navigator.of(context).pop();

      final String snackText = copiedToClipboard
          ? 'Ссылка-подсказка скопирована! Отправь её в чат${gotFirstBonus ? " (+30 ⚡ начислено)" : ""} 🎁'
          : 'Открытка отправлена! Когда близкий откроет её, ты получишь +100 энергии${gotFirstBonus ? " (+30 ⚡ уже начислено)" : ""} 🎁';

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.deepGold,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: Text(
              snackText,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedGift = _giftOptions[_selectedGiftIndex];
    final double sheetHeight =
        (MediaQuery.of(context).size.height * 0.84).clamp(480.0, 680.0);

    return Container(
      height: sheetHeight,
      padding: EdgeInsets.only(
        top: 12,
        left: 18,
        right: 18,
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: AppTheme.creamBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: AppTheme.matteGold.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.champagne,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 12),

          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Почта Тайного Санты 🎁',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 21,
                    ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Выбери желание и отправь красивую подсказку',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                  ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 14),

          // 1. Выбор адресата («Для него» / «Для нее»)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.champagne.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.matteGold.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                _RecipientTab(
                  title: 'Для него (Парню / Мужу)',
                  isSelected: _isForHim,
                  onTap: () {
                    AudioService().playSfx('sfx/sfx_tap.mp3');
                    setState(() => _isForHim = true);
                  },
                ),
                _RecipientTab(
                  title: 'Для нее (Подруге)',
                  isSelected: !_isForHim,
                  onTap: () {
                    AudioService().playSfx('sfx/sfx_tap.mp3');
                    setState(() => _isForHim = false);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Горизонтальная карусель выбора подарка
          Text(
            '1. На что намекнем?',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 16,
                ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 112,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _giftOptions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = _giftOptions[index];
                  final bool isSelected = index == _selectedGiftIndex;

                  return GestureDetector(
                    onTap: () {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      setState(() => _selectedGiftIndex = index);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 96,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.matteGold.withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.matteGold
                              : AppTheme.champagne,
                          width: isSelected ? 2.0 : 1.0,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SafeAssetImage(
                            item.assetPath,
                            width: 52,
                            height: 52,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontSize: 11,
                                  height: 1.15,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: AppTheme.darkEspresso,
                                ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Предпросмотр открытки, которую увидит получатель
          Text(
            '2. Так откроется твой конверт:',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 16,
                ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B3B2B), Color(0xFF28523D)],
                ),
                border: Border.all(color: AppTheme.matteGold, width: 1.5),
              ),
              child: Row(
                children: [
                  SafeAssetImage(
                    selectedGift.assetPath,
                    width: 72,
                    height: 72,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'СЕКРЕТ ЖЕЛАНИЙ 2027',
                          style: TextStyle(
                            color: AppTheme.champagne,
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Flexible(
                          child: Text(
                            _previewCardText,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4. Кнопка отправки ссылки
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isSending ? null : _sendHintLink,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Отправить намек в ВК / Мессенджер ✨',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipientTab extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _RecipientTab({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.matteGold : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                title,
                maxLines: 1,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppTheme.darkEspresso,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
