import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';

import '../../../core/season/season_manager.dart';
import '../components/merge_item_component.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';
import 'safe_sprite_loader.dart';

enum MergeChainType {
  idea('idea', 'Идея', [
    'merge_items/idea_01_yarn.webp',
    'merge_items/idea_02_notebook.webp',
    'merge_items/idea_03_pen.webp',
    'merge_items/idea_04_sketch.webp',
    'merge_items/idea_05_plan.webp',
    'merge_items/idea_06_gold_key.webp',
  ]),
  resource('resource', 'Ресурс', [
    'merge_items/res_01_bean.webp',
    'merge_items/res_02_turka.webp',
    'merge_items/res_03_cup.webp',
    'merge_items/res_04_croissant.webp',
    'merge_items/res_05_breakfast.webp',
    'merge_items/res_06_spa_pass.webp',
  ]),
  holiday('holiday', 'Праздник', [
    'merge_items/ny_01_cone.webp',
    'merge_items/ny_02_twig.webp',
    'merge_items/ny_03_bauble.webp',
    'merge_items/ny_04_garland.webp',
    'merge_items/ny_05_tree.webp',
    'merge_items/ny_06_gift_2027.webp',
  ]);

  final String key;
  final String title;
  final List<String> levelAssets;
  const MergeChainType(this.key, this.title, this.levelAssets);
}

class GridItemData {
  final String id;
  final MergeChainType chain;
  final int level; // 1..6
  final bool isGenerator;
  bool isBubble;
  DateTime? bubbleExpiresAt;
  int row;
  int col;

  GridItemData({
    required this.id,
    required this.chain,
    required this.level,
    this.isGenerator = false,
    this.isBubble = false,
    this.bubbleExpiresAt,
    required this.row,
    required this.col,
  });

  String get assetPath {
    if (isGenerator) {
      return chain == MergeChainType.idea
          ? 'merge_items/gen_dreamcatcher.webp'
          : 'merge_items/gen_typewriter.webp';
    }
    final idx = (level - 1).clamp(0, chain.levelAssets.length - 1);
    return chain.levelAssets[idx];
  }
}

class MergeFlameGame extends FlameGame {
  static const int cols = 7;
  static const int rows = 9;

  final VoidCallback onResourcesChanged;
  final VoidCallback onGridUpdated;
  final void Function(GridItemData bubbleItem) onBubbleTapped;
  final VoidCallback onOutOfEnergy;

  MergeFlameGame({
    required this.onResourcesChanged,
    required this.onGridUpdated,
    required this.onBubbleTapped,
    required this.onOutOfEnergy,
  });

  double cellSize = 44.0;
  Vector2 gridOrigin = Vector2.zero();

  final List<GridItemData> items = [];
  final Map<String, MergeItemComponent> _pieceComponents = {};
  final Random _rng = Random();

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Указываем корень ассетов для Flame
    images.prefix = 'assets/images/';
    _recalculateGridGeometry();
    _seedInitialBoard();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _recalculateGridGeometry();
    _syncAllComponentsPosition();
  }

  /// Динамический расчет размера клеток 7x9 под экран любого смартфона
  void _recalculateGridGeometry() {
    if (size.x <= 0 || size.y <= 0) return;

    const double paddingH = 20.0;
    const double paddingV = 12.0;

    final double maxW = (size.x - paddingH) / cols;
    final double maxH = (size.y - paddingV) / rows;
    cellSize = min(maxW, maxH);

    final double totalW = cellSize * cols;
    final double totalH = cellSize * rows;

    gridOrigin = Vector2((size.x - totalW) / 2, (size.y - totalH) / 2);
  }

  Vector2 cellCenter(int row, int col) {
    return Vector2(
      gridOrigin.x + (col + 0.5) * cellSize,
      gridOrigin.y + (row + 0.5) * cellSize,
    );
  }

  void _syncAllComponentsPosition() {
    for (final item in items) {
      final comp = _pieceComponents[item.id];
      if (comp != null && !comp.isDragging) {
        comp.size = Vector2.all(cellSize * 0.86);
        comp.position = cellCenter(item.row, item.col);
      }
    }
  }

  /// Стартовое наполнение поля (2 генератора и несколько предметов 1-го уровня)
  void _seedInitialBoard() {
    _spawnItem(
      GridItemData(
        id: 'gen_1',
        chain: MergeChainType.idea,
        level: 0,
        isGenerator: true,
        row: 4,
        col: 2,
      ),
    );
    _spawnItem(
      GridItemData(
        id: 'gen_2',
        chain: MergeChainType.resource,
        level: 0,
        isGenerator: true,
        row: 4,
        col: 4,
      ),
    );

    // Несколько стартовых предметов для мгновенного первого слияния
    _spawnItem(
      GridItemData(
        id: 'init_1',
        chain: MergeChainType.idea,
        level: 1,
        row: 3,
        col: 2,
      ),
    );
    _spawnItem(
      GridItemData(
        id: 'init_2',
        chain: MergeChainType.idea,
        level: 1,
        row: 3,
        col: 3,
      ),
    );
    _spawnItem(
      GridItemData(
        id: 'init_3',
        chain: MergeChainType.resource,
        level: 1,
        row: 5,
        col: 4,
      ),
    );
    onGridUpdated();
  }

  Future<void> _spawnItem(GridItemData data) async {
    items.add(data);
    final sprite = await SafeSpriteLoader.load(this, data.assetPath);
    Sprite? bubbleSprite;
    if (data.isBubble) {
      bubbleSprite = await SafeSpriteLoader.load(
        this,
        'merge_items/ui_bubble_overlay.webp',
      );
    }

    final comp = MergeItemComponent(
      data: data,
      itemSprite: sprite,
      bubbleSprite: bubbleSprite,
      gameRef: this,
    );
    _pieceComponents[data.id] = comp;
    add(comp);
  }

  GridItemData? getItemAt(int row, int col) {
    for (final item in items) {
      if (item.row == row && item.col == col) return item;
    }
    return null;
  }

  /// Поиск ближайшей свободной клетки вокруг генератора
  (int, int)? _findFreeCellNear(int centerRow, int centerCol) {
    final List<(int, int)> free = [];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (getItemAt(r, c) == null) {
          free.add((r, c));
        }
      }
    }
    if (free.isEmpty) return null;

    free.sort((a, b) {
      final distA = (a.$1 - centerRow).abs() + (a.$2 - centerCol).abs();
      final distB = (b.$1 - centerRow).abs() + (b.$2 - centerCol).abs();
      return distA.compareTo(distB);
    });
    return free.first;
  }

  /// Клик по генератору: тратит 1 ед. энергии и создает предмет 1-го уровня
  Future<void> onGeneratorTapped(GridItemData generator) async {
    final freeCell = _findFreeCellNear(generator.row, generator.col);
    if (freeCell == null) return; // Поле заполнено

    final bool spent = await StorageService().spendEnergy(1);
    if (!spent) {
      onOutOfEnergy();
      return;
    }

    onResourcesChanged();
    await AudioService().playSfx('sfx/sfx_tap.mp3');

    // В новогодний сезон генератор «Ловец снов» с шансом 35% выдает праздничный элемент
    MergeChainType spawnedChain = generator.chain;
    if (generator.chain == MergeChainType.idea &&
        SeasonManager().isNewYearActive() &&
        _rng.nextDouble() < 0.35) {
      spawnedChain = MergeChainType.holiday;
    }

    final newItem = GridItemData(
      id: 'item_${DateTime.now().microsecondsSinceEpoch}',
      chain: spawnedChain,
      level: 1,
      row: freeCell.$1,
      col: freeCell.$2,
    );

    await _spawnItem(newItem);
    _spawnSparkles(cellCenter(freeCell.$1, freeCell.$2), count: 8);
    onGridUpdated();
  }

  /// Завершение перетаскивания предмета: проверка слияния или перемещения
  Future<void> handlePieceDrop(MergeItemComponent draggedPiece) async {
    final pos = draggedPiece.position;
    final int targetCol = ((pos.x - gridOrigin.x) / cellSize).floor();
    final int targetRow = ((pos.y - gridOrigin.y) / cellSize).floor();

    // Проверка выхода за пределы сетки 7x9
    if (targetRow < 0 ||
        targetRow >= rows ||
        targetCol < 0 ||
        targetCol >= cols) {
      draggedPiece.position = cellCenter(
        draggedPiece.data.row,
        draggedPiece.data.col,
      );
      return;
    }

    final draggedData = draggedPiece.data;
    if (targetRow == draggedData.row && targetCol == draggedData.col) {
      draggedPiece.position = cellCenter(draggedData.row, draggedData.col);
      return;
    }

    final targetData = getItemAt(targetRow, targetCol);

    // 1. Клетка свободна -> просто перемещаем предмет
    if (targetData == null) {
      draggedData.row = targetRow;
      draggedData.col = targetCol;
      draggedPiece.position = cellCenter(targetRow, targetCol);
      await AudioService().playSfx('sfx/sfx_paper_stick.mp3');
      return;
    }

    // 2. Слияние двух одинаковых предметов (одна цепочка и один уровень < 6)
    if (!draggedData.isGenerator &&
        !targetData.isGenerator &&
        !draggedData.isBubble &&
        !targetData.isBubble &&
        draggedData.chain == targetData.chain &&
        draggedData.level == targetData.level &&
        draggedData.level < 6) {
      final int nextLevel = draggedData.level + 1;
      final chain = draggedData.chain;

      // Удаляем оба старых предмета
      _removeItem(draggedData);
      _removeItem(targetData);

      // Создаем новый предмет следующего уровня
      final merged = GridItemData(
        id: 'merged_${DateTime.now().microsecondsSinceEpoch}',
        chain: chain,
        level: nextLevel,
        row: targetRow,
        col: targetCol,
      );
      await _spawnItem(merged);

      // Звук слияния, вибрация и золотые частицы
      await AudioService().playSfx('sfx/sfx_merge.mp3');
      AudioService().triggerMediumHaptic();
      _spawnSparkles(cellCenter(targetRow, targetCol), count: 18);

      // Механика «Пузырей»: при слиянии 5+ уровня с шансом 25% появляется дубликат в пузыре
      if (nextLevel >= 5 && _rng.nextDouble() < 0.25) {
        final bubbleCell = _findFreeCellNear(targetRow, targetCol);
        if (bubbleCell != null) {
          final bubbleCopy = GridItemData(
            id: 'bubble_${DateTime.now().microsecondsSinceEpoch}',
            chain: chain,
            level: nextLevel,
            isBubble: true,
            bubbleExpiresAt: DateTime.now().add(const Duration(seconds: 60)),
            row: bubbleCell.$1,
            col: bubbleCell.$2,
          );
          await _spawnItem(bubbleCopy);
          await AudioService().playSfx('sfx/sfx_bubble.mp3');
        }
      }

      onGridUpdated();
      return;
    }

    // 2б. Объединение двух предметов максимального (6-го) уровня -> превращаются в +25 Звёздной пыли ✨
    if (!draggedData.isGenerator &&
        !targetData.isGenerator &&
        !draggedData.isBubble &&
        !targetData.isBubble &&
        draggedData.chain == targetData.chain &&
        draggedData.level == 6 &&
        targetData.level == 6) {
      _removeItem(draggedData);
      _removeItem(targetData);

      await StorageService().addStardust(25);
      onResourcesChanged();
      await AudioService().playSfx('sfx/sfx_merge.mp3');
      AudioService().triggerMediumHaptic();
      _spawnSparkles(cellCenter(targetRow, targetCol), count: 28);

      onGridUpdated();
      return;
    }

    // 3. Обмен местами, если предметы разные
    final oldRow = draggedData.row;
    final oldCol = draggedData.col;

    draggedData.row = targetRow;
    draggedData.col = targetCol;
    targetData.row = oldRow;
    targetData.col = oldCol;

    draggedPiece.position = cellCenter(targetRow, targetCol);
    _pieceComponents[targetData.id]?.position = cellCenter(oldRow, oldCol);
    await AudioService().playSfx('sfx/sfx_tap.mp3');
  }

  void _removeItem(GridItemData data) {
    items.removeWhere((e) => e.id == data.id);
    final comp = _pieceComponents.remove(data.id);
    comp?.removeFromParent();
  }

  /// Списание предмета с поля при выполнении заказа с верхней ленты
  void consumeItemForOrder(MergeChainType chain, int level) {
    final match = items.firstWhere(
      (e) =>
          !e.isGenerator && !e.isBubble && e.chain == chain && e.level == level,
    );
    _spawnSparkles(cellCenter(match.row, match.col), count: 22);
    _removeItem(match);
    onGridUpdated();
  }

  /// Разблокировка пузыря (после просмотра рекламы или траты кристаллов)
  Future<void> unlockBubble(GridItemData bubbleData) async {
    bubbleData.isBubble = false;
    bubbleData.bubbleExpiresAt = null;
    final comp = _pieceComponents[bubbleData.id];
    comp?.clearBubbleOverlay();
    await AudioService().playSfx('sfx/sfx_bubble.mp3');
    _spawnSparkles(cellCenter(bubbleData.row, bubbleData.col), count: 16);
    onGridUpdated();
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Проверяем истечение 60-секундного таймера у пузырей
    final now = DateTime.now();
    final expired = items
        .where(
          (e) =>
              e.isBubble &&
              e.bubbleExpiresAt != null &&
              now.isAfter(e.bubbleExpiresAt!),
        )
        .toList();

    for (final item in expired) {
      _removeItem(item);
    }
    if (expired.isNotEmpty) {
      onGridUpdated();
    }
  }

  @override
  void render(Canvas canvas) {
    // Отрисовка эстетичной шахматной сетки 7x9 в цветах «тихой роскоши»
    final paintLight = Paint()
      ..color = const Color(0xFFF7F3EE).withValues(alpha: 0.78);
    final paintDark = Paint()
      ..color = const Color(0xFFE5D1B8).withValues(alpha: 0.55);
    final borderPaint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            gridOrigin.x + c * cellSize + 1.5,
            gridOrigin.y + r * cellSize + 1.5,
            cellSize - 3,
            cellSize - 3,
          ),
          const Radius.circular(8),
        );
        canvas.drawRRect(rect, (r + c).isEven ? paintLight : paintDark);
        canvas.drawRRect(rect, borderPaint);
      }
    }

    super.render(canvas);
  }

  /// Золотые частицы звездной пыли при слиянии
  void _spawnSparkles(Vector2 origin, {int count = 14}) {
    add(
      ParticleSystemComponent(
        particle: Particle.generate(
          count: count,
          lifespan: 0.55,
          generator: (i) {
            final angle = _rng.nextDouble() * pi * 2;
            final speed = 40 + _rng.nextDouble() * 75;
            return AcceleratedParticle(
              position: origin.clone(),
              speed: Vector2(cos(angle) * speed, sin(angle) * speed),
              acceleration: Vector2(0, 60),
              child: CircleParticle(
                radius: 2.5 + _rng.nextDouble() * 2.0,
                paint: Paint()..color = const Color(0xFFD4AF37),
              ),
            );
          },
        ),
      ),
    );
  }
}
