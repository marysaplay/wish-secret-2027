import 'dart:math';

import '../../../core/constants/game_balance.dart';
import 'merge_flame_game.dart';

class BubbleSpawner {
  final Random _rng;

  // Максимум 2 активных пузыря одновременно, чтобы не блокировать поле 7×9
  static const int maxActiveBubblesOnGrid = 2;

  BubbleSpawner({Random? random}) : _rng = random ?? Random();

  /// Проверяет, должен ли появиться дубликат в пузыре после слияния.
  /// Возвращает готовый [GridItemData] или `null`, если шанс не сработал.
  GridItemData? tryCreateBubbleForMerge({
    required MergeChainType mergedChain,
    required int mergedLevel,
    required (int, int)? freeCell,
    required List<GridItemData> currentItems,
  }) {
    // 1. Проверяем минимальный уровень предмета (5+ уровень)
    if (mergedLevel < GameBalance.bubbleMinLevel) return null;

    // 2. Проверяем наличие свободной клетки рядом
    if (freeCell == null) return null;

    // 3. Проверяем лимит уже висящих на поле пузырей
    final int activeBubblesCount = currentItems
        .where((item) => item.isBubble)
        .length;
    if (activeBubblesCount >= maxActiveBubblesOnGrid) return null;

    // 4. Бросок кубика (шанс 25% по умолчанию)
    if (_rng.nextDouble() >= GameBalance.bubbleSpawnChance) return null;

    final now = DateTime.now();
    return GridItemData(
      id: 'bubble_${now.microsecondsSinceEpoch}',
      chain: mergedChain,
      level: mergedLevel,
      isBubble: true,
      bubbleExpiresAt: now.add(
        const Duration(seconds: GameBalance.bubbleLifetimeSeconds),
      ),
      row: freeCell.$1,
      col: freeCell.$2,
    );
  }

  /// Возвращает оставшееся количество секунд до исчезновения пузыря (от 0 до 60)
  int getRemainingSeconds(GridItemData bubbleItem) {
    final expiresAt = bubbleItem.bubbleExpiresAt;
    if (!bubbleItem.isBubble || expiresAt == null) return 0;

    final diff = expiresAt.difference(DateTime.now()).inSeconds;
    return diff.clamp(0, GameBalance.bubbleLifetimeSeconds);
  }

  /// Форматирует оставшееся время пузыря в строку вида `00:45`
  String formatRemainingTime(GridItemData bubbleItem) {
    final totalSec = getRemainingSeconds(bubbleItem);
    final mins = (totalSec ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSec % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  /// Возвращает список пузырей, у которых истекли 60 секунд
  List<GridItemData> collectExpiredBubbles(List<GridItemData> currentItems) {
    final now = DateTime.now();
    return currentItems
        .where(
          (item) =>
              item.isBubble &&
              item.bubbleExpiresAt != null &&
              now.isAfter(item.bubbleExpiresAt!),
        )
        .toList();
  }

  /// Стоимость выкупа пузыря за кристаллы (в зависимости от уровня предмета)
  int getCrystalUnlockCost(int itemLevel) {
    if (itemLevel >= 6) {
      return GameBalance.bubbleUnlockCrystalsCost +
          10; // 25 кристаллов за 6-й ур.
    }
    return GameBalance.bubbleUnlockCrystalsCost; // 15 кристаллов за 5-й ур.
  }
}
