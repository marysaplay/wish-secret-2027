import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class SafeSpriteLoader {
  SafeSpriteLoader._();

  static final Map<String, Sprite> _fallbackCache = {};

  /// Безопасно загружает спрайт для Flame.
  /// Если файл .webp отсутствует, генерирует эстетичную золотую заглушку.
  static Future<Sprite> load(FlameGame game, String relativePath) async {
    try {
      return await game.loadSprite(relativePath);
    } catch (_) {
      if (_fallbackCache.containsKey(relativePath)) {
        return _fallbackCache[relativePath]!;
      }
      final fallbackSprite = await _createProceduralSprite(relativePath);
      _fallbackCache[relativePath] = fallbackSprite;
      return fallbackSprite;
    }
  }

  static Future<Sprite> _createProceduralSprite(String path) async {
    const double size = 128.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));

    if (path.contains('bubble')) {
      _drawBubbleFallback(canvas, size);
    } else if (path.contains('gen_')) {
      _drawGeneratorFallback(canvas, size,
          isDreamcatcher: path.contains('dream'));
    } else {
      _drawItemFallback(canvas, size, path);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    return Sprite(image);
  }

  /// Заглушка для мыльного пузыря (ui_bubble_overlay.webp)
  static void _drawBubbleFallback(Canvas canvas, double size) {
    final center = Offset(size / 2, size / 2);
    final radius = size * 0.46;

    final fillPaint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        radius,
        [
          Colors.white.withValues(alpha: 0.08),
          AppColors.softGoldShimmer.withValues(alpha: 0.35),
        ],
      );

    final strokePaint = Paint()
      ..color = AppColors.matteGold.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, fillPaint);
    canvas.drawCircle(center, radius, strokePaint);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size * 0.34, size * 0.32),
        width: 18,
        height: 10,
      ),
      highlightPaint,
    );
  }

  /// Заглушка для генераторов («Ловец снов» и «Печатная машинка»)
  static void _drawGeneratorFallback(
    Canvas canvas,
    double size, {
    required bool isDreamcatcher,
  }) {
    final center = Offset(size / 2, size / 2);
    final radius = size * 0.42;

    final bgPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size, size),
        const [Color(0xFF1B3B2B), Color(0xFF2D5540)],
      );

    final borderPaint = Paint()
      ..color = AppColors.matteGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawCircle(center, radius, borderPaint);

    // Рисуем четырехконечную звезду в центре генератора
    _drawStar(
      canvas,
      center: center,
      radius: isDreamcatcher ? 26.0 : 22.0,
      color: AppColors.matteGold,
    );
  }

  /// Заглушка для обычных предметов цепочек (Идея, Ресурс, Праздник)
  static void _drawItemFallback(Canvas canvas, double size, String path) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(12, 12, size - 24, size - 24),
      const Radius.circular(26),
    );

    final Color tintColor;
    if (path.contains('ny_')) {
      tintColor = const Color(0xFFE6F0EA); // Изумрудный оттенок для праздника
    } else if (path.contains('res_')) {
      tintColor = const Color(0xFFF5E6E4); // Пудровый оттенок для ресурса
    } else {
      tintColor = AppColors.warmIvory; // Кремовый оттенок для идеи
    }

    final fillPaint = Paint()..color = tintColor;
    final borderPaint = Paint()
      ..color = AppColors.matteGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;

    canvas.drawRRect(rect, fillPaint);
    canvas.drawRRect(rect, borderPaint);

    // Определяем уровень предмета из имени файла (01..06) и рисуем точки уровня
    final int level = _extractLevelFromPath(path);
    _drawStar(
      canvas,
      center: Offset(size / 2, size * 0.44),
      radius: 16.0 + level * 1.8,
      color: AppColors.deepGold,
    );

    final dotPaint = Paint()..color = AppColors.matteGold;
    final double totalDotsWidth = (level - 1) * 11.0;
    final double startX = (size - totalDotsWidth) / 2;

    for (int i = 0; i < level; i++) {
      canvas.drawCircle(
        Offset(startX + i * 11.0, size * 0.75),
        3.2,
        dotPaint,
      );
    }
  }

  static int _extractLevelFromPath(String path) {
    for (int lvl = 6; lvl >= 1; lvl--) {
      if (path.contains('_0$lvl')) return lvl;
    }
    return 1;
  }

  static void _drawStar(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final double inner = radius * 0.28;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner,
        center.dy - inner,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner,
        center.dy + inner,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner,
        center.dy + inner,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner,
        center.dy - inner,
        center.dx,
        center.dy - radius,
      )
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }
}
