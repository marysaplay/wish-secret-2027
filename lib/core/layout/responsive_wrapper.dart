import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../season/season_manager.dart';

class ResponsiveWrapper extends StatelessWidget {
  final Widget child;
  final double maxGameWidth;

  const ResponsiveWrapper({
    super.key,
    required this.child,
    this.maxGameWidth = 500.0,
  });

  @override
  Widget build(BuildContext context) {
    final bool isNy = SeasonManager().isNewYearActive();

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWideScreen = constraints.maxWidth > maxGameWidth;

        // На обычных смартфонах (iPhone 13–17, Android) отдаём 100% экрана без рамок
        if (!isWideScreen) {
          return child;
        }

        // На iPad, складных устройствах и десктоп-браузерах (ВК / Яндекс Игры)
        // центрируем вертикальный холст 9:16 и оформляем боковые поля
        return Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: isNy
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF12291E),
                      Color(0xFF1B3B2B),
                      Color(0xFF12291E),
                    ],
                  )
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFDCC7AE),
                      AppColors.champagne,
                      Color(0xFFDCC7AE),
                    ],
                  ),
          ),
          child: Center(
            child: Container(
              width: maxGameWidth,
              height: constraints.maxHeight,
              decoration: BoxDecoration(
                color: AppColors.creamBackground,
                border: Border.symmetric(
                  vertical: BorderSide(
                    color: AppColors.matteGold.withValues(alpha: 0.65),
                    width: 1.5,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 32,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: ClipRect(child: child),
            ),
          ),
        );
      },
    );
  }
}
