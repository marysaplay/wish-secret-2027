import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/constants/game_balance.dart';
import 'audio_service.dart';
import 'storage_service.dart';

// =========================================================================
// JS-ИНТЕРОП ДЛЯ БРАУЗЕРНЫХ СОБЫТИЙ ВИДИМОСТИ ВКЛАДКИ (ВК / ЯНДЕКС ИГРЫ / ОК)
// =========================================================================

@JS('document')
external _WebDocument? get _webDocument;

@JS('window')
external _WebWindow? get _webWindow;

extension type _WebDocument(JSObject _) implements JSObject {
  external JSBoolean get hidden;
  external void addEventListener(JSString type, JSFunction listener);
  external void removeEventListener(JSString type, JSFunction listener);
}

extension type _WebWindow(JSObject _) implements JSObject {
  external void addEventListener(JSString type, JSFunction listener);
  external void removeEventListener(JSString type, JSFunction listener);
}

// =========================================================================
// НАБЛЮДАТЕЛЬ ЖИЗНЕННОГО ЦИКЛА ЗВУКА И РЕКЛАМЫ
// =========================================================================

class AdLifecycleObserver with WidgetsBindingObserver {
  static final AdLifecycleObserver _instance = AdLifecycleObserver._internal();
  factory AdLifecycleObserver() => _instance;
  AdLifecycleObserver._internal();

  bool _isRegistered = false;
  DateTime? _lastInterstitialShownAt;

  JSFunction? _visibilityListener;
  JSFunction? _pageHideListener;
  JSFunction? _pageShowListener;

  /// Регистрация слушателей ОС и браузера (вызывать при запуске приложения)
  void startObserving() {
    if (_isRegistered) return;

    // 1. Наблюдатель жизненного цикла Flutter (Android / iOS / Web)
    WidgetsBinding.instance.addObserver(this);

    // 2. Дополнительные слушатели DOM для VK Mini Apps и Яндекс Игр
    if (kIsWeb) {
      _attachWebListeners();
    }

    _isRegistered = true;
  }

  /// Отписка при завершении работы приложения
  void stopObserving() {
    if (!_isRegistered) return;

    WidgetsBinding.instance.removeObserver(this);

    if (kIsWeb) {
      _detachWebListeners();
    }

    _isRegistered = false;
  }

  void _attachWebListeners() {
    final doc = _webDocument;
    final win = _webWindow;
    if (doc == null || win == null) return;

    _visibilityListener = (() {
      final isHidden = doc.hidden.toDart;
      if (isHidden) {
        AudioService().pauseOnBackground();
      } else {
        AudioService().resumeFromBackground();
      }
    }).toJS;

    _pageHideListener = (() {
      AudioService().pauseOnBackground();
    }).toJS;

    _pageShowListener = (() {
      AudioService().resumeFromBackground();
    }).toJS;

    doc.addEventListener('visibilitychange'.toJS, _visibilityListener!);
    win.addEventListener('pagehide'.toJS, _pageHideListener!);
    win.addEventListener('pageshow'.toJS, _pageShowListener!);
  }

  void _detachWebListeners() {
    final doc = _webDocument;
    final win = _webWindow;
    if (doc == null || win == null) return;

    if (_visibilityListener != null) {
      doc.removeEventListener('visibilitychange'.toJS, _visibilityListener!);
    }
    if (_pageHideListener != null) {
      win.removeEventListener('pagehide'.toJS, _pageHideListener!);
    }
    if (_pageShowListener != null) {
      win.removeEventListener('pageshow'.toJS, _pageShowListener!);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // Мгновенно глушим музыку и звуки при уходе в фон или открытии рекламного окна
        AudioService().pauseOnBackground();
        break;
      case AppLifecycleState.resumed:
        // Возвращаем музыку, только если сейчас не идет рекламный ролик
        AudioService().resumeFromBackground();
        break;
    }
  }

  // =========================================================================
  // КОНТРОЛЬ ЧАСТОТЫ МЕЖСТРАНИЧНОЙ РЕКЛАМЫ (INTERSTITIAL GUARD)
  // =========================================================================

  /// Проверяет, можно ли показать мягкий Interstitial-ролик:
  /// 1. Игрок не совершал покупок (любая покупка отключает Interstitial навсегда)
  /// 2. Прошло не менее 4 минут (240 сек) с прошлого показа
  bool canShowInterstitialNow() {
    final storage = StorageService();
    final bool adsDisabledByPurchase =
        storage.getBool('ads_disabled_by_purchase') ||
        storage.hasPremiumBalanceSet ||
        storage.maxPhotoSlots > GameBalance.freePhotoSlots;

    if (adsDisabledByPurchase) return false;

    final lastShown = _lastInterstitialShownAt;
    if (lastShown == null) return true;

    final elapsedSeconds = DateTime.now().difference(lastShown).inSeconds;
    return elapsedSeconds >= GameBalance.interstitialMinIntervalSec;
  }

  /// Фиксирует время показа Interstitial-рекламы
  void markInterstitialShown() {
    _lastInterstitialShownAt = DateTime.now();
  }
}
