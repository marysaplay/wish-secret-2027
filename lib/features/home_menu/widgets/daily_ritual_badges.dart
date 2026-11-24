import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/zodiac_calculator.dart';

/// Бейдж кнопки «Карта дня» (Скретч-карта с аффирмациями)
class DailyAffirmationBadge extends StatelessWidget {
  final bool isOpenedToday;
  final Animation<double> pulseAnimation;
  final VoidCallback onTap;
  final bool isCompact;

  const DailyAffirmationBadge({
    super.key,
    required this.isOpenedToday,
    required this.pulseAnimation,
    required this.onTap,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasUnread = !isOpenedToday;

    final badgeContent = isCompact
        ? AppTheme.buildGlassCard(
            padding: const EdgeInsets.all(8),
            borderRadius: 14,
            child: _EnvelopeIconWithDot(
              hasUnread: hasUnread,
              width: 22,
              height: 28,
            ),
          )
        : AppTheme.buildGlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            borderRadius: 18,
            child: Row(
              children: [
                _EnvelopeIconWithDot(
                  hasUnread: hasUnread,
                  width: 24,
                  height: 32,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Карта дня',
                          maxLines: 1,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.sp.clamp(11.0, 14.0),
                                  ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          isOpenedToday ? 'Открыта' : 'Послание',
                          maxLines: 1,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 11.sp.clamp(10.0, 12.0),
                                    color: hasUnread
                                        ? AppColors.deepGold
                                        : AppColors.softTaupe,
                                    fontWeight: hasUnread
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );

    return GestureDetector(
      onTap: onTap,
      child: hasUnread
          ? ScaleTransition(scale: pulseAnimation, child: badgeContent)
          : badgeContent,
    );
  }
}

/// Бейдж кнопки «Голос Звезд» (Золотой медальон + созвездие знака зодиака)
class ZodiacVoiceBadge extends StatelessWidget {
  final ZodiacSign? zodiacSign;
  final bool isOpenedToday;
  final Animation<double> pulseAnimation;
  final VoidCallback onTap;
  final bool isCompact;

  const ZodiacVoiceBadge({
    super.key,
    required this.zodiacSign,
    required this.isOpenedToday,
    required this.pulseAnimation,
    required this.onTap,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasUnread = !isOpenedToday;

    final badgeContent = isCompact
        ? AppTheme.buildGlassCard(
            padding: const EdgeInsets.all(8),
            borderRadius: 14,
            child: _MedallionWithConstellation(
              zodiacSign: zodiacSign,
              hasUnread: hasUnread,
              width: 22,
              height: 28,
            ),
          )
        : AppTheme.buildGlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            borderRadius: 18,
            child: Row(
              children: [
                _MedallionWithConstellation(
                  zodiacSign: zodiacSign,
                  hasUnread: hasUnread,
                  width: 24,
                  height: 32,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Голос Звезд',
                          maxLines: 1,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.sp.clamp(11.0, 14.0),
                                  ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          zodiacSign?.russianName ?? 'Выбрать знак',
                          maxLines: 1,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 11.sp.clamp(10.0, 12.0),
                                    color: hasUnread
                                        ? AppColors.deepGold
                                        : AppColors.softTaupe,
                                    fontWeight: hasUnread
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );

    return GestureDetector(
      onTap: onTap,
      child: hasUnread
          ? ScaleTransition(scale: pulseAnimation, child: badgeContent)
          : badgeContent,
    );
  }
}

class _EnvelopeIconWithDot extends StatelessWidget {
  final bool hasUnread;
  final double width;
  final double height;

  const _EnvelopeIconWithDot({
    required this.hasUnread,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          SvgPicture.asset(
            AppAssets.icEnvelope,
            width: width,
            height: height,
            placeholderBuilder: (_) => Icon(
              Icons.mail_outline_rounded,
              size: width * 0.85,
              color: AppColors.deepGold,
            ),
          ),
          if (hasUnread)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.matteGold,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.matteGold.withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MedallionWithConstellation extends StatelessWidget {
  final ZodiacSign? zodiacSign;
  final bool hasUnread;
  final double width;
  final double height;

  const _MedallionWithConstellation({
    required this.zodiacSign,
    required this.hasUnread,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Подложка-медальон
          SvgPicture.asset(
            AppAssets.icZodiacMedallion,
            width: width,
            height: height,
            placeholderBuilder: (_) => Icon(
              Icons.auto_awesome_outlined,
              size: width * 0.85,
              color: AppColors.deepGold,
            ),
          ),
          // Созвездие игрока поверх медальона (если дата рождения уже указана)
          if (zodiacSign != null)
            SvgPicture.asset(
              zodiacSign!.iconPath,
              width: width * 0.72,
              height: height * 0.72,
            ),
          if (hasUnread)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.matteGold,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.matteGold.withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
