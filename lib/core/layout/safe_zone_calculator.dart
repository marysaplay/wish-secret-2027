import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../platform_adapters/platform_service.dart';

class SafeZoneCalculator {
  SafeZoneCalculator._();

  // Минимальные безопасные отступы для устройств с Dynamic Island (iPhone 16–17)
  static const double _minDynamicIslandTop = 54.0;
  static const double _minBottomIndicator = 20.0;
  // Запас для нижней панели браузера Safari / WebView внутри ВК на iOS
  static const double _minIosWebBottom = 38.0;

  /// Возвращает итоговые безопасные отступы экрана с учетом:
  /// 1. Системных вырезов (iPhone 13–17, Android cutouts)
  /// 2. Верхней и нижней шторки мини-приложения ВКонтакте (VKWebAppGetInsets)
  /// 3. Нижней панели Safari в мобильном Web на iOS
  static EdgeInsets getEffectiveSafeInsets(BuildContext context) {
    final mediaPadding = MediaQuery.paddingOf(context);
    final platformInsets = PlatformService.instance.getPlatformInsets();

    // Суммируем верхний отступ ОС и отступ шторки ВК
    final double totalTop = mediaPadding.top + platformInsets.top;
    double totalBottom = max(mediaPadding.bottom, platformInsets.bottom);

    // В iOS Safari / ВК WebView mediaPadding.bottom часто равен 0,
    // хотя нижняя панель браузера перекрывает нижнюю часть viewport
    if (kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        totalBottom < _minIosWebBottom) {
      totalBottom = _minIosWebBottom;
    }

    return EdgeInsets.only(
      top: totalTop,
      bottom: totalBottom,
      left: max(mediaPadding.left, platformInsets.left),
      right: max(mediaPadding.right, platformInsets.right),
    );
  }

  /// Проверяет, имеет ли экран глубокий верхний вырез (Dynamic Island)
  static bool hasDeepTopNotch(BuildContext context) {
    return MediaQuery.paddingOf(context).top >= _minDynamicIslandTop;
  }

  /// Возвращает рекомендуемый верхний отступ для контента под панелью HUD
  static double getContentTopOffset(
    BuildContext context, {
    double hudHeight = 68.0,
  }) {
    final insets = getEffectiveSafeInsets(context);
    return insets.top + hudHeight;
  }

  /// Возвращает рекомендуемый нижний отступ над панелью навигации
  static double getContentBottomOffset(
    BuildContext context, {
    double navBarHeight = 76.0,
  }) {
    final insets = getEffectiveSafeInsets(context);
    final bottomSafe = max(insets.bottom, _minBottomIndicator);
    return bottomSafe + navBarHeight;
  }

  /// Ограничивает относительные координаты (0.0 - 1.0) стикеров и фото на доске,
  /// чтобы элементы не перекрывались верхним HUD и нижней навигацией
  static Offset clampBoardNormalizedPosition({
    required double relX,
    required double relY,
    required double itemWidthFraction,
    required double itemHeightFraction,
  }) {
    const double minRelX = 0.04;
    final double maxRelX = (0.96 - itemWidthFraction).clamp(0.1, 0.85);

    const double minRelY = 0.16; // Ниже верхнего HUD и кнопок ритуалов
    final double maxRelY = (0.84 - itemHeightFraction).clamp(0.2, 0.82);

    return Offset(relX.clamp(minRelX, maxRelX), relY.clamp(minRelY, maxRelY));
  }

  /// Безопасные отступы при экспорте обоев и карточек 9:16 для Сторис ВК
  /// (защищает композицию от перекрытия аватаркой сверху и полем ответа снизу)
  static EdgeInsets getStoryExportSafePadding(Size canvasSize) {
    return EdgeInsets.only(
      top: canvasSize.height * 0.11,
      bottom: canvasSize.height * 0.14,
      left: canvasSize.width * 0.07,
      right: canvasSize.width * 0.07,
    );
  }
}
