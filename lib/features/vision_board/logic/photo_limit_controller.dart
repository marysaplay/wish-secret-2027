import 'package:flutter/foundation.dart';

import '../../../core/constants/game_balance.dart';
import '../../../services/storage_service.dart';

enum PhotoLimitCheckResult { allowed, slotLimitReached, redesignLimitReached }

class PhotoLimitController extends ChangeNotifier {
  final StorageService _storage = StorageService();

  /// Максимально доступное игроку количество личных фото на доске
  int get maxAllowedSlots => _storage.maxPhotoSlots;

  /// Оставшееся количество попыток переделки композиции
  int get remainingRedesigns => _storage.remainingRedesigns;

  /// Безлимитный ли статус у игрока («Творец» 499 ₽)
  bool get isUnlimitedPlan =>
      maxAllowedSlots >= GameBalance.slotsPhotoPack499 ||
      remainingRedesigns >= GameBalance.redesignsPhotoPack499;

  /// Можно ли скрыть водяной знак при экспорте обоев
  bool get canRemoveWatermark =>
      _storage.isWatermarkRemoved || _storage.hasPremiumBalanceSet;

  /// Проверяет, может ли игрок добавить ещё одно личное фото
  PhotoLimitCheckResult canAddPersonalPhoto(int currentPhotosCount) {
    if (isUnlimitedPlan) return PhotoLimitCheckResult.allowed;
    if (currentPhotosCount >= maxAllowedSlots) {
      return PhotoLimitCheckResult.slotLimitReached;
    }
    return PhotoLimitCheckResult.allowed;
  }

  /// Проверяет, доступна ли переделка композиции / замена уже загруженного фото
  PhotoLimitCheckResult canRedesignBoard() {
    if (isUnlimitedPlan) return PhotoLimitCheckResult.allowed;
    if (remainingRedesigns <= 0) {
      return PhotoLimitCheckResult.redesignLimitReached;
    }
    return PhotoLimitCheckResult.allowed;
  }

  /// Списывает 1 попытку переделки композиции (при замене фото или сбросе доски)
  Future<bool> consumeRedesignAttempt() async {
    if (isUnlimitedPlan) return true;
    final bool ok = await _storage.consumeRedesignAttempt();
    if (ok) {
      notifyListeners();
    }
    return ok;
  }

  /// Возвращает оставшееся число свободных слотов под фото
  int getRemainingPhotoSlots(int currentPhotosCount) {
    if (isUnlimitedPlan) return 999;
    return (maxAllowedSlots - currentPhotosCount).clamp(0, 999);
  }

  /// Подбирает оптимальный пакет для апгрейда в Эстетик-бутике
  String getRecommendedUpgradeSku() {
    if (maxAllowedSlots < GameBalance.slotsPhotoPack99) {
      return GameBalance.skuPhotoPack99; // «Вдохновение» (99 ₽)
    }
    if (maxAllowedSlots < GameBalance.slotsPhotoPack249) {
      return GameBalance.skuPhotoPack249; // «Архитектор 2027» (249 ₽)
    }
    return GameBalance.skuPhotoPack499; // «Безлимит Творец» (499 ₽)
  }

  /// Форматирует строку статуса для отображения в UI
  String formatLimitsSummary(int currentPhotosCount) {
    if (isUnlimitedPlan) {
      return 'Безлимит фото и переделок ✨';
    }
    return 'Фото: $currentPhotosCount/$maxAllowedSlots • Переделок: $remainingRedesigns';
  }
}
