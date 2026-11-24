import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:applovin_max/applovin_max.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../services/notification_service.dart';
import 'platform_service.dart';

class GlobalStoreAdapter extends PlatformService {
  // Ключи SDK (заменить на боевые из кабинетов RevenueCat и AppLovin MAX)
  static const String _revenueCatAppleKey = 'appl_placeholder_key';
  static const String _revenueCatGoogleKey = 'goog_placeholder_key';
  static const String _appLovinSdkKey = 'applovin_max_sdk_key';

  static String get _rewardedAdUnitId =>
      Platform.isIOS ? 'ios_rewarded_unit_id' : 'android_rewarded_unit_id';

  static String get _interstitialAdUnitId => Platform.isIOS
      ? 'ios_interstitial_unit_id'
      : 'android_interstitial_unit_id';

  Completer<bool>? _rewardedCompleter;
  bool _rewardedEarned = false;
  Completer<void>? _interstitialCompleter;

  @override
  Future<void> init() async {
    try {
      // 1. Инициализация RevenueCat (App Store / Google Play)
      await Purchases.setLogLevel(LogLevel.warn);
      final config = PurchasesConfiguration(
        Platform.isIOS ? _revenueCatAppleKey : _revenueCatGoogleKey,
      );
      await Purchases.configure(config);

      // 2. Инициализация AppLovin MAX и слушателей рекламных событий
      await AppLovinMAX.initialize(_appLovinSdkKey);
      _setupAdListeners();

      AppLovinMAX.loadRewardedAd(_rewardedAdUnitId);
      AppLovinMAX.loadInterstitial(_interstitialAdUnitId);
    } catch (e) {
      debugPrint('GlobalStoreAdapter init error: $e');
    }
  }

  void _setupAdListeners() {
    AppLovinMAX.setRewardedAdListener(
      RewardedAdListener(
        onAdLoadedCallback: (_) {},
        onAdLoadFailedCallback: (_, error) {
          debugPrint('AppLovin Rewarded load failed: ${error.message}');
        },
        onAdDisplayedCallback: (_) {},
        onAdDisplayFailedCallback: (_, error) {
          debugPrint('AppLovin Rewarded display failed: ${error.message}');
          _rewardedCompleter?.complete(false);
          _rewardedCompleter = null;
          AppLovinMAX.loadRewardedAd(_rewardedAdUnitId);
        },
        onAdClickedCallback: (_) {},
        onAdHiddenCallback: (_) {
          _rewardedCompleter?.complete(_rewardedEarned);
          _rewardedCompleter = null;
          _rewardedEarned = false;
          AppLovinMAX.loadRewardedAd(_rewardedAdUnitId);
        },
        onAdReceivedRewardCallback: (_, reward) {
          _rewardedEarned = true;
        },
      ),
    );

    AppLovinMAX.setInterstitialListener(
      InterstitialListener(
        onAdLoadedCallback: (_) {},
        onAdLoadFailedCallback: (_, error) {
          debugPrint('AppLovin Interstitial load failed: ${error.message}');
        },
        onAdDisplayedCallback: (_) {},
        onAdDisplayFailedCallback: (_, error) {
          _interstitialCompleter?.complete();
          _interstitialCompleter = null;
          AppLovinMAX.loadInterstitial(_interstitialAdUnitId);
        },
        onAdClickedCallback: (_) {},
        onAdHiddenCallback: (_) {
          _interstitialCompleter?.complete();
          _interstitialCompleter = null;
          AppLovinMAX.loadInterstitial(_interstitialAdUnitId);
        },
      ),
    );
  }

  @override
  EdgeInsets getPlatformInsets() => EdgeInsets.zero;

  @override
  Future<PlatformUserProfile?> signIn() async {
    // В мировой версии привязка идет через Apple ID / Google Play Games
    // Возвращаем null для продолжения работы через гостевой UUID или нативный вход
    return null;
  }

  /// Показ Rewarded Video через AppLovin MAX (звук глушится в PlatformService)
  @override
  Future<bool> showRewardedAdInternal() async {
    final bool isReady =
        (await AppLovinMAX.isRewardedAdReady(_rewardedAdUnitId)) ?? false;
    if (!isReady) {
      AppLovinMAX.loadRewardedAd(_rewardedAdUnitId);
      return false;
    }

    _rewardedEarned = false;
    _rewardedCompleter = Completer<bool>();
    AppLovinMAX.showRewardedAd(_rewardedAdUnitId);
    return _rewardedCompleter!.future;
  }

  /// Показ Interstitial через AppLovin MAX
  @override
  Future<void> showInterstitialAdInternal() async {
    final bool isReady =
        (await AppLovinMAX.isInterstitialReady(_interstitialAdUnitId)) ?? false;
    if (!isReady) {
      AppLovinMAX.loadInterstitial(_interstitialAdUnitId);
      return;
    }

    _interstitialCompleter = Completer<void>();
    AppLovinMAX.showInterstitial(_interstitialAdUnitId);
    return _interstitialCompleter!.future;
  }

  /// Покупка пакета через RevenueCat (App Store / Google Play)
  @override
  Future<bool> purchaseProduct(String productId) async {
    try {
      final products = await Purchases.getProducts([productId]);
      if (products.isEmpty) {
        debugPrint('RevenueCat product not found: $productId');
        return false;
      }

      await Purchases.purchaseStoreProduct(products.first);
      return true;
    } catch (e) {
      debugPrint('RevenueCat purchase [$productId] cancelled or failed: $e');
      return false;
    }
  }

  /// Экспорт карты желаний в Сторис / мессенджеры через системную шторку iOS/Android
  @override
  Future<bool> shareToStories({
    required Uint8List imageBytes,
    required String referralLink,
  }) async {
    return shareToWallOrSystem(
      imageBytes: imageBytes,
      messageText: 'My 2027 Vision Board ✨ Create yours: $referralLink',
      referralLink: referralLink,
    );
  }

  @override
  Future<bool> shareToWallOrSystem({
    required Uint8List imageBytes,
    required String messageText,
    required String referralLink,
  }) async {
    try {
      if (imageBytes.isNotEmpty) {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/wish_secret_vision_board_2027.png');
        await file.writeAsBytes(imageBytes);

        await Share.shareXFiles([
          XFile(file.path),
        ], text: '$messageText\n$referralLink');
      } else {
        await Share.share('$messageText\n$referralLink');
      }
      return true;
    } catch (e) {
      debugPrint('GlobalStore share error: $e');
      return false;
    }
  }

  @override
  Future<void> openInviteFriendsBox() async {
    await Share.share(
      'Creating my 2027 Vision Board in Wish Secret ✨ Join me and unlock exclusive stickers!',
    );
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    return NotificationService().requestPermissions();
  }
}
