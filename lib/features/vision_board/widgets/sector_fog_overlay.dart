import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../services/audio_service.dart';
import '../data/board_item_model.dart';

class SectorFogOverlay extends StatefulWidget {
  final BoardSector sector;
  final int unlockCostStardust;
  final int currentStardust;
  final bool isUnlocked;
  final Future<bool> Function(BoardSector sector, int cost) onUnlockRequested;
  final VoidCallback onNotEnoughStardust;

  const SectorFogOverlay({
    super.key,
    required this.sector,
    required this.unlockCostStardust,
    required this.currentStardust,
    required this.isUnlocked,
    required this.onUnlockRequested,
    required this.onNotEnoughStardust,
  });

  @override
  State<SectorFogOverlay> createState() => _SectorFogOverlayState();
}

class _SectorFogOverlayState extends State<SectorFogOverlay> {
  bool _isUnlocking = false;

  Future<void> _handleTap() async {
    if (widget.isUnlocked || _isUnlocking) return;

    if (widget.currentStardust < widget.unlockCostStardust) {
      await AudioService().playSfx('sfx/sfx_tap.mp3');
      widget.onNotEnoughStardust();
      return;
    }

    setState(() => _isUnlocking = true);
    final bool success = await widget.onUnlockRequested(
      widget.sector,
      widget.unlockCostStardust,
    );

    if (success) {
      await AudioService().playSfx('sfx/sfx_merge.mp3');
      AudioService().triggerMediumHaptic();
    }

    if (mounted) {
      setState(() => _isUnlocking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canAfford = widget.currentStardust >= widget.unlockCostStardust;

    return IgnorePointer(
      ignoring: widget.isUnlocked,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
        opacity: widget.isUnlocked ? 0.0 : 1.0,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
          scale: widget.isUnlocked ? 1.06 : 1.0,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22.r),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: Container(
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22.r),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.creamBackground.withValues(alpha: 0.72),
                      AppColors.champagne.withValues(alpha: 0.65),
                    ],
                  ),
                  border: Border.all(
                    color: AppColors.matteGold.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.matteGold.withValues(alpha: 0.14),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Иконка золотого замочка
                    Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.warmIvory.withValues(alpha: 0.9),
                        border: Border.all(
                          color: AppColors.matteGold.withValues(alpha: 0.5),
                        ),
                      ),
                      child: SvgPicture.asset(
                        AppAssets.icLock,
                        width: 20.w,
                        height: 26.h,
                      ),
                    ),
                    SizedBox(height: 8.h),

                    // Название закрытого сектора доски
                    Text(
                      widget.sector.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 16.sp,
                        color: AppColors.darkEspresso,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 10.h),

                    // Кнопка открытия за Звездную пыль
                    GestureDetector(
                      onTap: _handleTap,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 7.h,
                        ),
                        decoration: BoxDecoration(
                          gradient: canAfford
                              ? AppColors.goldButtonGradient
                              : null,
                          color: canAfford
                              ? null
                              : AppColors.warmIvory.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(
                            color: AppColors.matteGold,
                            width: 1.1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SvgPicture.asset(
                              AppAssets.icStar,
                              width: 15.w,
                              height: 19.h,
                            ),
                            SizedBox(width: 5.w),
                            Text(
                              '${widget.unlockCostStardust}',
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                                color: canAfford
                                    ? Colors.white
                                    : AppColors.deepGold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
