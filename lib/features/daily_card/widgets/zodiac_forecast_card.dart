import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/zodiac_calculator.dart';

class ZodiacForecastCard extends StatelessWidget {
  final ZodiacSign sign;
  final String forecastText;
  final bool isNewYearSeason;
  final bool isGuestSign;

  const ZodiacForecastCard({
    super.key,
    required this.sign,
    required this.forecastText,
    required this.isNewYearSeason,
    this.isGuestSign = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isNy = isNewYearSeason;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient:
            isNy ? AppColors.nyEmeraldGradient : AppColors.classicCardGradient,
        border: Border.all(
          color: AppColors.matteGold,
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowWarm,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Верхний бейдж знака и стихии
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.matteGold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.matteGold.withValues(alpha: 0.55),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${sign.russianName.toUpperCase()} • ${sign.element.title.toUpperCase()}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                          color:
                              isNy ? AppColors.champagne : AppColors.deepGold,
                        ),
                  ),
                ),
              ),
              if (isGuestSign) ...[
                const SizedBox(height: 6),
                Text(
                  '✨ Совет звезд для близкого человека ✨',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color:
                        isNy ? AppColors.softGoldShimmer : AppColors.deepGold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),

          const SizedBox(height: 10),

          // Вертикальная иконка созвездия
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isNy
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.champagne.withValues(alpha: 0.35),
              border: Border.all(
                color: AppColors.matteGold.withValues(alpha: 0.65),
                width: 1.2,
              ),
            ),
            child: SvgPicture.asset(
              sign.iconPath,
              width: 44,
              height: 58,
            ),
          ),

          const SizedBox(height: 10),

          // Текст персонального астропрогноза (адаптируется под любую высоту)
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '«$forecastText»',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontSize: 19.sp.clamp(16.0, 21.0),
                          height: 1.38,
                          color: isNy ? Colors.white : AppColors.darkEspresso,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Нижняя подпись карточки
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Divider(
                color: AppColors.matteGold.withValues(alpha: 0.45),
                indent: 36,
                endIndent: 36,
              ),
              const SizedBox(height: 4),
              Text(
                'Голос Звезд • Секрет Желаний 2027',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 11,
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
