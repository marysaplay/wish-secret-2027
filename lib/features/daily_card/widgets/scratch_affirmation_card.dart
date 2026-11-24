import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:scratcher/scratcher.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../services/audio_service.dart';

class ScratchAffirmationCard extends StatefulWidget {
  final String affirmationText;
  final bool isNewYearSeason;
  final bool isAlreadyRevealed;
  final VoidCallback onRevealed;

  const ScratchAffirmationCard({
    super.key,
    required this.affirmationText,
    required this.isNewYearSeason,
    required this.isAlreadyRevealed,
    required this.onRevealed,
  });

  @override
  State<ScratchAffirmationCard> createState() => _ScratchAffirmationCardState();
}

class _ScratchAffirmationCardState extends State<ScratchAffirmationCard> {
  final GlobalKey<ScratcherState> _scratcherKey = GlobalKey<ScratcherState>();
  bool _hasTriggeredScratchSfx = false;
  bool _isRevealed = false;

  @override
  void initState() {
    super.initState();
    _isRevealed = widget.isAlreadyRevealed;

    if (_isRevealed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scratcherKey.currentState?.reveal(duration: Duration.zero);
      });
    }
  }

  void _handleScratchProgress(double percent) {
    if (!_hasTriggeredScratchSfx && percent > 2.0 && percent < 45.0) {
      _hasTriggeredScratchSfx = true;
      AudioService().playSfx('sfx/sfx_scratch.mp3', withHaptic: true);
    }
  }

  void _handleRevealThreshold() {
    if (_isRevealed) return;
    setState(() => _isRevealed = true);

    _scratcherKey.currentState?.reveal(
      duration: const Duration(milliseconds: 420),
    );
    widget.onRevealed();
  }

  @override
  Widget build(BuildContext context) {
    final cardContent = _buildCardBody(context);

    if (widget.isAlreadyRevealed) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(24.r),
        child: cardContent,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24.r),
      child: Scratcher(
        key: _scratcherKey,
        brushSize: 40.w,
        threshold: 45,
        image: Image.asset(AppAssets.scratchCardCover, fit: BoxFit.cover),
        onChange: _handleScratchProgress,
        onThreshold: _handleRevealThreshold,
        child: cardContent,
      ),
    );
  }

  Widget _buildCardBody(BuildContext context) {
    final bool isNy = widget.isNewYearSeason;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.r),
        gradient: isNy
            ? AppColors.nyEmeraldGradient
            : AppColors.classicCardGradient,
        border: Border.all(color: AppColors.matteGold, width: 1.6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: AppColors.matteGold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: AppColors.matteGold.withValues(alpha: 0.55),
              ),
            ),
            child: Text(
              isNy ? 'КАРТА МЕЧТЫ 2027' : 'АФФИРМАЦИЯ ДНЯ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.1,
                color: isNy ? AppColors.champagne : AppColors.deepGold,
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            child: Text(
              '«${widget.affirmationText}»',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: 22.sp,
                height: 1.38,
                color: isNy ? Colors.white : AppColors.darkEspresso,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          Column(
            children: [
              Divider(
                color: AppColors.matteGold.withValues(alpha: 0.45),
                indent: 40.w,
                endIndent: 40.w,
              ),
              SizedBox(height: 4.h),
              Text(
                'Секрет Желаний • 2027',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 12.sp,
                  color: isNy
                      ? AppColors.champagne.withValues(alpha: 0.85)
                      : AppColors.softTaupe,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
