import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class StardustParticles {
  StardustParticles._();

  static final Random _rng = Random();

  /// Создает вспышку из четырехконечных золотых звезд и искр при слиянии предметов
  static ParticleSystemComponent burst({
    required Vector2 origin,
    int count = 16,
    double lifespan = 0.65,
    bool isHighLevel = false,
  }) {
    final int totalParticles = isHighLevel ? count + 10 : count;

    return ParticleSystemComponent(
      priority: 150,
      particle: Particle.generate(
        count: totalParticles,
        lifespan: lifespan,
        generator: (index) {
          final double angle = _rng.nextDouble() * pi * 2;
          final double speed =
              (isHighLevel ? 55.0 : 40.0) +
              _rng.nextDouble() * (isHighLevel ? 95.0 : 70.0);
          final bool isFourPointStar = index % 3 == 0;

          final Color particleColor = index.isEven
              ? AppColors.matteGold
              : AppColors.softGoldShimmer;

          return AcceleratedParticle(
            position: origin.clone(),
            speed: Vector2(cos(angle) * speed, sin(angle) * speed),
            acceleration: Vector2(0, 45), // Мягкое плавное опускание пыльцы
            child: ComputedParticle(
              renderer: (canvas, particle) {
                final double progress = particle.progress;
                // Плавное затухание в конце жизни частицы
                final double opacity = (1.0 - progress).clamp(0.0, 1.0);
                final double currentScale = 1.0 - progress * 0.45;

                final paint = Paint()
                  ..color = particleColor.withValues(alpha: opacity)
                  ..style = PaintingStyle.fill;

                if (isFourPointStar) {
                  _drawFourPointStar(
                    canvas,
                    radius: (isHighLevel ? 6.5 : 5.0) * currentScale,
                    paint: paint,
                  );
                } else {
                  canvas.drawCircle(
                    Offset.zero,
                    (2.2 + _rng.nextDouble() * 1.4) * currentScale,
                    paint,
                  );
                }
              },
            ),
          );
        },
      ),
    );
  }

  /// Создает мягкую золотую волну-ореол при клике по генератору или открытии пузыря
  static ParticleSystemComponent softRing({
    required Vector2 origin,
    double maxRadius = 38.0,
    double lifespan = 0.45,
  }) {
    return ParticleSystemComponent(
      priority: 140,
      particle: ComputedParticle(
        lifespan: lifespan,
        renderer: (canvas, particle) {
          final double t = Curves.easeOutCubic.transform(particle.progress);
          final double opacity = (1.0 - particle.progress) * 0.65;

          final ringPaint = Paint()
            ..color = AppColors.matteGold.withValues(alpha: opacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0 * (1.0 - t * 0.5);

          canvas.drawCircle(
            Offset(origin.x, origin.y),
            8.0 + maxRadius * t,
            ringPaint,
          );
        },
      ),
    );
  }

  /// Отрисовка фирменной четырехконечной звезды (в стиле иконки ic_star.svg)
  static void _drawFourPointStar(
    Canvas canvas, {
    required double radius,
    required Paint paint,
  }) {
    final double inner = radius * 0.28;
    final path = Path()
      ..moveTo(0, -radius)
      ..quadraticBezierTo(inner, -inner, radius, 0)
      ..quadraticBezierTo(inner, inner, 0, radius)
      ..quadraticBezierTo(-inner, inner, -radius, 0)
      ..quadraticBezierTo(-inner, -inner, 0, -radius)
      ..close();

    canvas.drawPath(path, paint);
  }
}
