import 'package:flutter/foundation.dart';

import '../../../services/storage_service.dart';

enum PhotoLimitCheckResult { allowed, slotLimitReached, redesignLimitReached }

class PhotoLimitController extends ChangeNotifier {
  final StorageService _storage = StorageService();

  /// Максимально доступное игроку количество личных фото на доске
  int get maxAllowedSlots => _storage.maxPhotoSlots;

  /// Оставшееся количество попыток переделки композиции
  int get remainingRedesigns => _storage.remainingRedesigns;

  /// Максимальный тариф («12 личных фото» или «Эстетика Баланса 2027»)
  bool get isUnlimitedPlan => maxAllowedSlots >= 12;

  /// Можно ли скрыть водяной знак при экспорте обоев
  bool get canRemoveWatermark =>
      _storage.isWatermarkRemoved || _storage.hasPremiumBalanceSet;

  /// Проверяет, может ли игрок добавить ещё одно личное фото
  PhotoLimitCheckResult canAddPersonalPhoto(int currentPhotosCount) {
    if (currentPhotosCount >= maxAllowedSlots) {
      return PhotoLimitCheckResult.slotLimitReached;
    }
    return PhotoLimitCheckResult.allowed;
  }

  /// Проверяет, доступна ли переделка композиции / замена уже загруженного фото
  PhotoLimitCheckResult canRedesignBoard() {
    if (remainingRedesigns <= 0) {
      return PhotoLimitCheckResult.redesignLimitReached;
    }
    return PhotoLimitCheckResult.allowed;
  }

  /// Списывает 1 попытку переделки композиции (при замене фото или сбросе доски)
  Future<bool> consumeRedesignAttempt() async {
    final bool ok = await _storage.consumeRedesignAttempt();
    if (ok) {
      notifyListeners();
    }
    return ok;
  }

  /// Возвращает оставшееся число свободных слотов под фото
  int getRemainingPhotoSlots(int currentPhotosCount) {
    return (maxAllowedSlots - currentPhotosCount).clamp(0, 999);
  }

  /// Подбирает актуальный пакет из Эстетик-бутика (6, 9 или 12 личных фото)
  String getRecommendedUpgradeSku() {
    if (maxAllowedSlots < 6) {
      return 'photo_pack_6_79'; // Пакет «6 личных фото» (79 ₽)
    }
    if (maxAllowedSlots < 9) {
      return 'photo_pack_9_129'; // Пакет «9 личных фото» (129 ₽)
    }
    return 'photo_pack_12_199'; // Пакет «12 личных фото» (199 ₽)
  }

  /// Форматирует строку статуса для отображения в UI
  String formatLimitsSummary(int currentPhotosCount) {
    return 'Фото: $currentPhotosCount/$maxAllowedSlots • Переделок: $remainingRedesigns';
  }
}
