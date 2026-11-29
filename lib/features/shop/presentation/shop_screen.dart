import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/season/season_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/safe_asset_image.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final StorageService _storage = StorageService();
  bool _isPurchasing = false;

  /// Определяем, запущена ли игра внутри ВКонтакте (VK Mini Apps / Игры ВК)
  bool get _isVkPlatform {
    final params = Uri.base.queryParameters;
    final fragment = Uri.base.fragment;
    return params.containsKey('vk_api_id') ||
        params.containsKey('vk_platform') ||
        params.containsKey('vk_user_id') ||
        fragment.contains('vk_api_id=') ||
        fragment.contains('vk_user_id=');
  }

  /// Форматирует цену: в голосах для ВКонтакте (1 голос = 7 ₽), в рублях для остальных платформ
  String _formatPrice({required int rubPrice, required int vkVotes}) {
    if (!_isVkPlatform) return '$rubPrice ₽';
    final int mod10 = vkVotes % 10;
    final int mod100 = vkVotes % 100;
    String word = 'голосов';
    if (mod100 < 11 || mod100 > 14) {
      if (mod10 == 1) {
        word = 'голос';
      } else if (mod10 >= 2 && mod10 <= 4) {
        word = 'голоса';
      }
    }
    return '$vkVotes $word';
  }

  /// Покупка коллекционного набора «Эстетика Баланса 2027» (399 ₽ / 57 голосов)
  Future<void> _buyPremiumBalanceSet() async {
    if (_storage.hasPremiumBalanceSet || _isPurchasing) return;
    setState(() => _isPurchasing = true);
    await AudioService().playSfx('sfx/sfx_tap.mp3');

    try {
      final bool success = await PlatformService.instance.purchaseProduct(
        'pack_premium_balance_399',
      );
      if (success) {
        await _storage.activatePremiumBalanceSet();
        await AudioService().playSfx('sfx/sfx_merge.mp3');
        AudioService().triggerMediumHaptic();
        if (!mounted) return;
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Коллекция «Эстетика Баланса 2027» открыта! +2 слота фото и +250 энергии ✨',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  /// Покупка фото-пакетов (6, 9 и 12 фото)
  Future<void> _buyPhotoPackage({
    required String productId,
    required String title,
    required int maxSlots,
    required int addRedesigns,
    required bool removeWatermark,
    required int bonusEnergy,
  }) async {
    if (_isPurchasing) return;
    setState(() => _isPurchasing = true);
    await AudioService().playSfx('sfx/sfx_tap.mp3');

    try {
      final bool success = await PlatformService.instance.purchaseProduct(
        productId,
      );
      if (success) {
        await _storage.applyPhotoPackage(
          newMaxSlots: maxSlots,
          addRedesigns: addRedesigns,
          removeWatermark: removeWatermark,
          bonusEnergy: bonusEnergy,
        );
        await AudioService().playSfx('sfx/sfx_merge.mp3');
        AudioService().triggerMediumHaptic();
        if (!mounted) return;
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Пакет «$title» успешно активирован! ✨')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  /// Получение бесплатного подарка за просмотр рекламы (с паузой музыки)
  Future<void> _claimAdGift({required bool isEnergy}) async {
    await AudioService().playSfx('sfx/sfx_tap.mp3');
    final bool rewarded =
        await PlatformService.instance.showRewardedAdWithAudioGuard();
    if (!rewarded) return;

    if (isEnergy) {
      await _storage.addEnergy(30);
    } else {
      await _storage.addCrystals(5);
    }
    await AudioService().playSfx('sfx/sfx_bubble.mp3');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bool isNy = SeasonManager().isNewYearActive();
    final EdgeInsets platformInsets =
        PlatformService.instance.getPlatformInsets();
    final bool hasPremiumSet = _storage.hasPremiumBalanceSet;

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            top: platformInsets.top + 6,
            left: 16,
            right: 16,
          ),
          child: Column(
            children: [
              // 1. Шапка магазина + баланс ресурсов
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      context.pop();
                    },
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: AppTheme.darkEspresso,
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Бонусы и декор',
                        maxLines: 1,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontSize: 22.sp.clamp(20.0, 25.0)),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 6),

              // Компактный HUD баланса
              AppTheme.buildGlassCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                borderRadius: 18,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _ShopHudItem(
                      svgPath: 'assets/ui/hud/ic_energy.svg',
                      value: '${_storage.energy}/100',
                    ),
                    _ShopHudItem(
                      svgPath: 'assets/ui/hud/ic_star.svg',
                      value: '${_storage.stardust}',
                    ),
                    _ShopHudItem(
                      svgPath: 'assets/ui/hud/ic_crystal.svg',
                      value: '${_storage.crystals}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Прокручиваемая витрина предложений
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ФЛАГМАНСКИЙ БАННЕР: Премиум-сет «Эстетика Баланса 2027» (399 ₽ / 57 голосов)
                      _buildPremiumBalanceBanner(hasPremiumSet),
                      const SizedBox(height: 16),

                      // СЕКЦИЯ 1: Подарки от Вселенной за рекламу
                      Text(
                        'Подарки дня ✨',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _AdGiftCard(
                              svgPath: 'assets/ui/shop/ic_shop_energy_pack.svg',
                              title: '+30 Энергии',
                              subtitle: 'За короткий ролик',
                              onTap: () => _claimAdGift(isEnergy: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _AdGiftCard(
                              svgPath:
                                  'assets/ui/shop/ic_shop_crystal_chest.svg',
                              title: '+5 Кристаллов',
                              subtitle: 'Сундук удачи',
                              onTap: () => _claimAdGift(isEnergy: false),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // СЕКЦИЯ 2: Пакеты для личных фотографий (6, 9, 12 шт.)
                      Text(
                        'Слоты для твоих фото (${_storage.maxPhotoSlots} из 12)',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 8),

                      _PhotoPackageTile(
                        title: 'Пакет «6 личных фото»',
                        description:
                            'До 6 фото на доске • 2 переделки • +60 энергии ⚡',
                        priceText: _formatPrice(rubPrice: 79, vkVotes: 11),
                        isOwned: _storage.maxPhotoSlots >= 6,
                        onBuy: () => _buyPhotoPackage(
                          productId: 'photo_pack_6_79',
                          title: '6 личных фото',
                          maxSlots: 6,
                          addRedesigns: 2,
                          removeWatermark: false,
                          bonusEnergy: 60,
                        ),
                      ),
                      const SizedBox(height: 10),

                      _PhotoPackageTile(
                        title: 'Пакет «9 личных фото»',
                        description:
                            'До 9 фото • 5 переделок • Формат «Без рамки» и зимние рамки + 120 энергии ⚡',
                        priceText: _formatPrice(rubPrice: 129, vkVotes: 18),
                        badgeText: 'ПОПУЛЯРНЫЙ',
                        isOwned: _storage.maxPhotoSlots >= 9,
                        onBuy: () => _buyPhotoPackage(
                          productId: 'photo_pack_9_129',
                          title: '9 личных фото',
                          maxSlots: 9,
                          addRedesigns: 5,
                          removeWatermark: false,
                          bonusEnergy: 120,
                        ),
                      ),
                      const SizedBox(height: 10),

                      _PhotoPackageTile(
                        title: 'Пакет «12 личных фото»',
                        description:
                            'Максимум 12 фото • 10 переделок • Формат «Без рамки», снятие логотипа при экспорте + 200 энергии ⚡',
                        priceText: _formatPrice(rubPrice: 199, vkVotes: 28),
                        badgeText: 'ХИТ',
                        isOwned: _storage.maxPhotoSlots >= 12,
                        onBuy: () => _buyPhotoPackage(
                          productId: 'photo_pack_12_199',
                          title: '12 личных фото',
                          maxSlots: 12,
                          addRedesigns: 10,
                          removeWatermark: true,
                          bonusEnergy: 200,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // СЕКЦИЯ 3: Сезонный пропуск (активен до 14 января 2027)
                      if (isNy) ...[
                        Text(
                          'Новогодний сезон 2027 🎄',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        _PhotoPackageTile(
                          title: 'Сезонный пропуск (21 день)',
                          description:
                              'Ежедневные кристаллы, рамка с гирляндой и фон «Изумрудный бархат»',
                          priceText: _formatPrice(rubPrice: 599, vkVotes: 85),
                          badgeText: 'ДО 14 ЯНВ',
                          isOwned: _storage.getBool('ny_season_pass_owned'),
                          onBuy: () async {
                            final ok = await PlatformService.instance
                                .purchaseProduct('ny_season_pass_599');
                            if (ok) {
                              await _storage.setBool(
                                'ny_season_pass_owned',
                                true,
                              );
                              await _storage.addCrystals(120);
                              if (mounted) setState(() {});
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Карточка флагманского набора «Эстетика Баланса 2027» (399 ₽ / 57 голосов)
  Widget _buildPremiumBalanceBanner(bool isOwned) {
    final String priceLabel = _formatPrice(rubPrice: 399, vkVotes: 55);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B3B2B), Color(0xFF2D5540)],
        ),
        border: Border.all(color: AppTheme.matteGold, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: AppTheme.matteGold.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/ui/shop/ic_shop_vip_crown.svg',
                width: 26,
                height: 34,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'КОЛЛЕКЦИЯ «ТИХАЯ РОСКОШЬ»',
                      style: TextStyle(
                        color: AppTheme.champagne,
                        fontSize: 10,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Эстетика Баланса 2027',
                        maxLines: 1,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(color: Colors.white, fontSize: 21),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Мини-галерея предметов из премиум-набора (с безопасными заглушками)
          SizedBox(
            height: 62,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: const [
                _PremPreviewItem('assets/images/frames/frame_prem_silk.webp'),
                _PremPreviewItem('assets/images/frames/frame_prem_suede.webp'),
                _PremPreviewItem('assets/images/stickers/prem_cozy_home.webp'),
                _PremPreviewItem(
                  'assets/images/stickers/prem_spa_weekend.webp',
                ),
                _PremPreviewItem(
                  'assets/images/stickers/prem_pilates_matcha.webp',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Text(
            '• 3 тактильные рамки (шелк, замша и латунь, кашемир)\n'
            '• 5 эстетичных стикеров желаний и 2 новых фона доски\n'
            '• +2 слота под личные фото (до 12 макс.), мелодия арфы и +250 энергии ⚡',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: isOwned ? null : _buyPremiumBalanceSet,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.matteGold,
                foregroundColor: AppTheme.darkEspresso,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  isOwned
                      ? 'Коллекция уже в твоей шкатулке ✓'
                      : 'Открыть навсегда за $priceLabel ✨',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isOwned ? Colors.white : AppTheme.darkEspresso,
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

class _PremPreviewItem extends StatelessWidget {
  final String assetPath;
  const _PremPreviewItem(this.assetPath);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.matteGold.withValues(alpha: 0.45)),
      ),
      child: SafeAssetImage(assetPath, fit: BoxFit.contain),
    );
  }
}

class _AdGiftCard extends StatelessWidget {
  final String svgPath;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdGiftCard({
    required this.svgPath,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AppTheme.buildGlassCard(
        padding: const EdgeInsets.all(12),
        borderRadius: 18,
        child: Column(
          children: [
            SvgPicture.asset(svgPath, width: 30, height: 38),
            const SizedBox(height: 6),
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            Text(
              '🎬 $subtitle',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 11,
                    color: AppTheme.deepGold,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPackageTile extends StatelessWidget {
  final String title;
  final String description;
  final String priceText;
  final String? badgeText;
  final bool isOwned;
  final VoidCallback onBuy;

  const _PhotoPackageTile({
    required this.title,
    required this.description,
    required this.priceText,
    this.badgeText,
    required this.isOwned,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return AppTheme.buildGlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                      ),
                    ),
                    if (badgeText != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.matteGold,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          badgeText!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 40,
            child: ElevatedButton(
              onPressed: isOwned ? null : onBuy,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isOwned ? 'Открыто ✓' : priceText,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopHudItem extends StatelessWidget {
  final String svgPath;
  final String value;

  const _ShopHudItem({required this.svgPath, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(svgPath, width: 18, height: 24),
        const SizedBox(width: 6),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 13.sp.clamp(12.0, 14.0),
              ),
        ),
      ],
    );
  }
}
