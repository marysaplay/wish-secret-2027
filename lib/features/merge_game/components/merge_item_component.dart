import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

import '../game/merge_flame_game.dart';

class MergeItemComponent extends PositionComponent
    with DragCallbacks, TapCallbacks {
  final GridItemData data;
  final Sprite itemSprite;
  Sprite? bubbleSprite;
  final MergeFlameGame gameRef;

  bool isDragging = false;
  double _animTime = 0.0;
  double _spawnProgress = 0.0;

  MergeItemComponent({
    required this.data,
    required this.itemSprite,
    this.bubbleSprite,
    required this.gameRef,
  }) : super(
          anchor: Anchor.center,
          size: Vector2.all(gameRef.cellSize * 0.86),
          position: gameRef.cellCenter(data.row, data.col),
          priority: 1,
        );

  /// Снимает оболочку мыльного пузыря после разблокировки за рекламу или кристаллы
  void clearBubbleOverlay() {
    bubbleSprite = null;
    _spawnProgress = 0.4; // Легкий пружинящий отскок при освобождении предмета
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animTime += dt;

    // Плавная анимация появления (0.0 -> 1.0 за 0.25 сек)
    if (_spawnProgress < 1.0) {
      _spawnProgress = (_spawnProgress + dt * 4.0).clamp(0.0, 1.0);
    }

    if (isDragging) return;

    // Расчет базового масштаба с учетом анимации появления
    final double easedSpawn = Curves.easeOutBack.transform(_spawnProgress);

    if (data.isGenerator) {
      // Генераторы («Ловец снов» и «Печатная машинка») мягко дышат, привлекая внимание
      final double breath = 1.0 + sin(_animTime * 2.6) * 0.035;
      scale = Vector2.all(easedSpawn * breath);
    } else if (data.isBubble) {
      // Пузырь с дубликатом слегка покачивается в воздухе
      final double floatScale = 1.0 + sin(_animTime * 3.5) * 0.045;
      scale = Vector2.all(easedSpawn * floatScale);
    } else {
      scale = Vector2.all(easedSpawn);
    }
  }

  @override
  void render(Canvas canvas) {
    // Мягкая тактильная тень под предметом на доске
    final shadowPaint = Paint()
      ..color =
          const Color(0xFF2D241E).withValues(alpha: isDragging ? 0.22 : 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x / 2, size.y * 0.86),
        width: size.x * 0.68,
        height: size.y * 0.22,
      ),
      shadowPaint,
    );

    // Отрисовка самого предмета
    itemSprite.render(canvas, size: size);

    // Если предмет в пузыре — рисуем полупрозрачную переливающуюся сферу поверх
    if (bubbleSprite != null) {
      bubbleSprite!.render(canvas, size: size * 1.12, position: -size * 0.06);
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (data.isBubble) {
      gameRef.onBubbleTapped(data);
      return;
    }
    if (data.isGenerator) {
      gameRef.onGeneratorTapped(data);
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    // Генераторы и заблокированные пузыри нельзя перетаскивать
    if (data.isGenerator || data.isBubble) return;

    isDragging = true;
    priority = 100;
    scale = Vector2.all(1.14);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (!isDragging) return;
    position += event.localDelta;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (!isDragging) return;

    isDragging = false;
    priority = 1;
    scale = Vector2.all(1.0);
    gameRef.handlePieceDrop(this);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    if (!isDragging) return;

    isDragging = false;
    priority = 1;
    scale = Vector2.all(1.0);
    position = gameRef.cellCenter(data.row, data.col);
  }
}
