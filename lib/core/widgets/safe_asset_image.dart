import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../season/season_manager.dart';

class SafeAssetImage extends StatelessWidget {
  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final WidgetBuilder? fallbackBuilder;
  final int? cacheWidth;

  const SafeAssetImage(
    this.assetPath, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.fallbackBuilder,
    this.cacheWidth,
  });

  int? _resolveCacheWidth() {
    if (cacheWidth != null) return cacheWidth;
    if (assetPath.contains('/boards/') || assetPath.contains('splash_bg')) {
      return 960;
    }
    if (width != null && width!.isFinite && width! > 0) {
      return (width! * 2.5).round().clamp(120, 600);
    }
    return 420;
  }

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: _resolveCacheWidth(),
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) {
        if (fallbackBuilder != null) {
          return fallbackBuilder!(context);
        }
        return _buildSmartPlaceholder(context);
      },
    );
  }

  Widget _buildSmartPlaceholder(BuildContext context) {
    final bool isNy = SeasonManager().isNewYearActive();

    // 1. Заглушка для фонов досок и поля слияния (boards/)
    if (assetPath.contains('/boards/') || assetPath.contains('splash_bg')) {
      final bool isEmerald = assetPath.contains('ny_emerald') || isNy;
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: isEmerald
              ? AppColors.nyEmeraldGradient
              : AppColors.classicCardGradient,
        ),
      );
    }

    // 2. Заглушка для рубашки скретч-карты дня (scratch_card_cover.webp)
    if (assetPath.contains('scratch_card_cover')) {
      return Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          gradient: AppColors.goldButtonGradient,
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome, color: Colors.white, size: 42),
              SizedBox(height: 8),
              Text(
                'Сотри золотой слой ✨',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 3. Заглушка для рамок личных фото с прозрачным окном (frames/)
    if (assetPath.contains('/frames/')) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.warmIvory,
            width: 10,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: AppColors.matteGold.withValues(alpha: 0.7),
              width: 1.2,
            ),
          ),
        ),
      );
    }

    // 4. Заглушка для стикеров, подарков Санты и предметов слияния
    final IconData iconData = _resolveIconByAssetName(assetPath);
    final double resolvedSize = (width ?? height ?? 64.0).clamp(28.0, 120.0);

    return Container(
      width: width ?? resolvedSize,
      height: height ?? resolvedSize,
      decoration: BoxDecoration(
        color: AppColors.warmIvory.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(resolvedSize * 0.24),
        border: Border.all(
          color: AppColors.matteGold.withValues(alpha: 0.75),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowWarm,
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          iconData,
          size: resolvedSize * 0.48,
          color: AppColors.deepGold,
        ),
      ),
    );
  }

  IconData _resolveIconByAssetName(String path) {
    if (path.contains('passport') ||
        path.contains('ticket') ||
        path.contains('suitcase')) {
      return Icons.flight_takeoff_rounded;
    }
    if (path.contains('home') ||
        path.contains('villa') ||
        path.contains('keys')) {
      return Icons.home_outlined;
    }
    if (path.contains('fin_') ||
        path.contains('card') ||
        path.contains('bag') ||
        path.contains('diamond')) {
      return Icons.diamond_outlined;
    }
    if (path.contains('lov_') ||
        path.contains('ring') ||
        path.contains('perfume')) {
      return Icons.favorite_border_rounded;
    }
    if (path.contains('spa') ||
        path.contains('yoga') ||
        path.contains('pilates')) {
      return Icons.spa_outlined;
    }
    if (path.contains('ny_') ||
        path.contains('gift') ||
        path.contains('santa')) {
      return Icons.card_giftcard_rounded;
    }
    return Icons.auto_awesome_rounded;
  }
}
