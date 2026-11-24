import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';

class ReferralTier {
  final int requiredFriends;
  final String title;
  final String rewardDescription;
  final String stickerAsset;

  const ReferralTier({
    required this.requiredFriends,
    required this.title,
    required this.rewardDescription,
    required this.stickerAsset,
  });
}

class ReferralPackSheet extends StatefulWidget {
  const ReferralPackSheet({super.key});

  @override
  State<ReferralPackSheet> createState() => _ReferralPackSheetState();
}

class _ReferralPackSheetState extends State<ReferralPackSheet> {
  final StorageService _storage = StorageService();

  static const List<ReferralTier> _tiers = [
    ReferralTier(
      requiredFriends: 1,
      title: 'Стикер «Розовый бриллиант»',
      rewardDescription: 'Редкий символ изобилия + 50 энергии ⚡',
      stickerAsset: 'assets/images/stickers/ref_01_diamond.webp',
    ),
    ReferralTier(
      requiredFriends: 2,
      title: 'Стикер «Билет в бизнес-класс»',
      rewardDescription: 'Путешествия мечты + 100 энергии ⚡',
      stickerAsset: 'assets/images/stickers/ref_02_vip_ticket.webp',
    ),
    ReferralTier(
      requiredFriends: 3,
      title: 'Стикер «Ключи от виллы у океана»',
      rewardDescription: 'Главный трофей круга + фон «Звездная пыль» ✨',
      stickerAsset: 'assets/images/stickers/ref_03_villa_keys.webp',
    ),
  ];

  int get _invitedCount =>
      _storage.getInt('invited_friends_count', defaultValue: 0);

  Future<void> _inviteFriends() async {
    await AudioService().playSfx('sfx/sfx_tap.mp3');
    final userId = _storage.guestUserId;
    final link = 'https://vk.com';

    await PlatformService.instance.openInviteFriendsBox();
    await PlatformService.instance.shareToWallOrSystem(
      imageBytes: Uint8List(0),
      messageText:
          'Собираю свою карту желаний на 2027 год ✨ Присоединяйся, и мы обе получим эксклюзивные стикеры: $link',
      referralLink: link,
    );
  }

  Future<void> _claimTierReward(ReferralTier tier) async {
    final claimKey = 'ref_tier_claimed_${tier.requiredFriends}';
    if (_storage.getBool(claimKey)) return;

    await AudioService().playSfx('sfx/sfx_merge.mp3');
    AudioService().triggerMediumHaptic();

    await _storage.setBool(claimKey, true);
    if (tier.requiredFriends == 1) await _storage.addEnergy(50);
    if (tier.requiredFriends == 2) await _storage.addEnergy(100);
    if (tier.requiredFriends == 3) {
      await _storage.addEnergy(150);
      await _storage.setBool('unlocked_bg_starry', true);
    }

    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${tier.title} добавлен в твою шкатулку! ✨')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.78.sh,
      padding: EdgeInsets.only(
        top: 12.h,
        left: 18.w,
        right: 18.w,
        bottom: MediaQuery.of(context).padding.bottom + 16.h,
      ),
      decoration: BoxDecoration(
        color: AppTheme.creamBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        border: Border(
          top: BorderSide(
            color: AppTheme.matteGold.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 42.w,
            height: 4.h,
            decoration: BoxDecoration(
              color: AppTheme.champagne,
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
          SizedBox(height: 14.h),
          Text(
            'Стикер-пак «Магия круга» ✨',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          SizedBox(height: 6.h),
          Text(
            'Эти 3 эксклюзивных стикера нельзя купить в магазине — они открываются только за подруг, собравших свой первый элемент на доске!',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: AppTheme.matteGold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppTheme.matteGold.withValues(alpha: 0.5),
              ),
            ),
            child: Text(
              'Приглашено подруг: $_invitedCount из 3',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.deepGold,
              ),
            ),
          ),
          SizedBox(height: 14.h),
          Expanded(
            child: ListView.separated(
              itemCount: _tiers.length,
              separatorBuilder: (_, __) => SizedBox(height: 10.h),
              itemBuilder: (context, index) {
                final tier = _tiers[index];
                final bool isUnlocked = _invitedCount >= tier.requiredFriends;
                final bool isClaimed = _storage.getBool(
                  'ref_tier_claimed_${tier.requiredFriends}',
                );

                return AppTheme.buildGlassCard(
                  padding: EdgeInsets.all(12.w),
                  borderRadius: 18,
                  child: Row(
                    children: [
                      Image.asset(tier.stickerAsset, width: 56.w, height: 56.w),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tier.title,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.sp,
                                  ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              tier.rewardDescription,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontSize: 12.sp),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8.w),
                      if (isClaimed)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.sageGreen,
                        )
                      else if (isUnlocked)
                        ElevatedButton(
                          onPressed: () => _claimTierReward(tier),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(horizontal: 12.w),
                          ),
                          child: const Text('Забрать'),
                        )
                      else
                        Text(
                          '${tier.requiredFriends} друг',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.softTaupe,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            height: 52.h,
            child: ElevatedButton(
              onPressed: _inviteFriends,
              child: Text(
                'Пригласить подруг в ВК 💌',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
