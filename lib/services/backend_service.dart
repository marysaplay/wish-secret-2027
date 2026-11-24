import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/game_balance.dart';
import '../platform_adapters/platform_service.dart';
import 'storage_service.dart';

class BackendService {
  static final BackendService _instance = BackendService._internal();
  factory BackendService() => _instance;
  BackendService._internal();

  // Параметры подключения к Supabase / PostgreSQL на российском VPS
  static const String _supabaseUrl = 'https://supabase.co';
  static const String _supabaseAnonKey = 'your-public-anon-key';

  bool _isInitialized = false;

  SupabaseClient? get _client =>
      _isInitialized ? Supabase.instance.client : null;

  /// Инициализация клиента Supabase (вызывать в main.dart после StorageService)
  Future<void> init() async {
    if (_isInitialized) return;
    if (_supabaseUrl.contains('your-project-id')) {
      debugPrint(
        'BackendService: работает в автономном локальном режиме (укажите URL Supabase)',
      );
      return;
    }

    try {
      await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);
      _isInitialized = true;
    } catch (e) {
      debugPrint('BackendService init error: $e');
    }
  }

  // =========================================================================
  // 1. СИНХРОНИЗАЦИЯ ПРОФИЛЯ ИГРОКА И КУПЛЕННЫХ ПАКЕТОВ
  // =========================================================================

  Future<void> syncPlayerProfile({PlatformUserProfile? platformProfile}) async {
    final db = _client;
    if (db == null) return;

    final storage = StorageService();
    final String guestId = storage.guestUserId;

    try {
      final payload = <String, dynamic>{
        'guest_uuid': guestId,
        'vk_user_id': platformProfile?.provider == 'vk'
            ? platformProfile?.platformUserId
            : storage.getString('vk_user_id'),
        'yandex_user_id': platformProfile?.provider == 'yandex'
            ? platformProfile?.platformUserId
            : null,
        'first_name':
            platformProfile?.firstName ??
            storage.getString('vk_user_name', defaultValue: 'Мечтательница'),
        'birth_date': storage.getString('user_birth_date'),
        'zodiac_key': storage.getString('user_zodiac_key'),
        'energy': storage.energy,
        'stardust': storage.stardust,
        'crystals': storage.crystals,
        'max_photo_slots': storage.maxPhotoSlots,
        'remaining_redesigns': storage.remainingRedesigns,
        'is_watermark_removed': storage.isWatermarkRemoved,
        'has_premium_balance_set': storage.hasPremiumBalanceSet,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      await db.from('players').upsert(payload, onConflict: 'guest_uuid');
    } catch (e) {
      debugPrint('BackendService syncPlayerProfile error: $e');
    }
  }

  /// Фиксация подтвержденной покупки в базе для защиты от переустановки игры
  Future<void> recordPurchase({
    required String productId,
    required String storeProvider,
    required int priceRub,
  }) async {
    final db = _client;
    if (db == null) return;

    try {
      await db.from('purchases').insert({
        'guest_uuid': StorageService().guestUserId,
        'product_id': productId,
        'store_provider': storeProvider,
        'price_rub': priceRub,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      await syncPlayerProfile();
    } catch (e) {
      debugPrint('BackendService recordPurchase error: $e');
    }
  }

  // =========================================================================
  // 2. РЕФЕРАЛЬНЫЙ СТИКЕР-ПАК «МАГИЯ КРУГА»
  // =========================================================================

  /// Сохраняет ID пригласившего друга при первом запуске по диплинку
  Future<void> registerReferralEntry(String inviterGuestUuid) async {
    final storage = StorageService();
    if (inviterGuestUuid.isEmpty ||
        inviterGuestUuid == storage.guestUserId ||
        storage.getString('invited_by_uuid') != null) {
      return;
    }

    await storage.setString('invited_by_uuid', inviterGuestUuid);

    final db = _client;
    if (db == null) return;

    try {
      await db.from('referrals').insert({
        'inviter_uuid': inviterGuestUuid,
        'invitee_uuid': storage.guestUserId,
        'is_activated': false,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('BackendService registerReferralEntry error: $e');
    }
  }

  /// Подтверждает активацию реферала после сборки первого элемента на доске
  Future<void> confirmFirstBoardItemBuilt() async {
    final storage = StorageService();
    final inviterUuid = storage.getString('invited_by_uuid');
    if (inviterUuid == null ||
        inviterUuid.isEmpty ||
        storage.getBool('referral_activation_sent')) {
      return;
    }

    await storage.setBool('referral_activation_sent', true);

    final db = _client;
    if (db == null) return;

    try {
      await db
          .from('referrals')
          .update({'is_activated': true})
          .eq('inviter_uuid', inviterUuid)
          .eq('invitee_uuid', storage.guestUserId);
    } catch (e) {
      debugPrint('BackendService confirmFirstBoardItemBuilt error: $e');
    }
  }

  /// Запрашивает актуальное количество подруг, выполнивших условие
  Future<int> fetchActivatedFriendsCount() async {
    final db = _client;
    final storage = StorageService();
    if (db == null) {
      return storage.getInt('invited_friends_count', defaultValue: 0);
    }

    try {
      final response = await db
          .from('referrals')
          .select('id')
          .eq('inviter_uuid', storage.guestUserId)
          .eq('is_activated', true);

      final int count = (response as List).length;
      await storage.setInt('invited_friends_count', count);
      return count;
    } catch (e) {
      debugPrint('BackendService fetchActivatedFriendsCount error: $e');
      return storage.getInt('invited_friends_count', defaultValue: 0);
    }
  }

  // =========================================================================
  // 3. «ТАЙНЫЙ САНТА ЖЕЛАНИЙ» (15–20 ДЕКАБРЯ)
  // =========================================================================

  /// Регистрирует отправленную открытку-намек в базе
  Future<String?> createSantaCard({
    required String giftStickerId,
    required bool isForHim,
  }) async {
    final db = _client;
    if (db == null) return null;

    try {
      final res = await db
          .from('secret_santa_cards')
          .insert({
            'sender_uuid': StorageService().guestUserId,
            'gift_sticker_id': giftStickerId,
            'is_for_him': isForHim,
            'is_opened': false,
            'reward_claimed': false,
            'created_at': DateTime.now().toUtc().toIso8601String(),
          })
          .select('id')
          .single();

      return res['id']?.toString();
    } catch (e) {
      debugPrint('BackendService createSantaCard error: $e');
      return null;
    }
  }

  /// Вызывается, когда получатель открывает ссылку Санты и жмет «Отправить лучик удачи»
  Future<void> confirmSantaCardOpened(String senderUuid) async {
    final db = _client;
    if (db == null || senderUuid.isEmpty) return;

    try {
      await db
          .from('secret_santa_cards')
          .update({'is_opened': true})
          .eq('sender_uuid', senderUuid)
          .eq('is_opened', false);
    } catch (e) {
      debugPrint('BackendService confirmSantaCardOpened error: $e');
    }
  }

  /// Проверка входящих наград (+100 энергии и рамка) за открытые близкими открытки
  Future<int> claimPendingSantaRewards() async {
    final db = _client;
    final storage = StorageService();
    if (db == null) return 0;

    try {
      final rows = await db
          .from('secret_santa_cards')
          .select('id')
          .eq('sender_uuid', storage.guestUserId)
          .eq('is_opened', true)
          .eq('reward_claimed', false);

      final list = rows as List;
      if (list.isEmpty) return 0;

      final ids = list.map((e) => e['id']).toList();
      await db
          .from('secret_santa_cards')
          .update({'reward_claimed': true})
          .inFilter('id', ids);

      final int totalEnergy =
          list.length * GameBalance.santaOpenedByFriendEnergy;
      await storage.addEnergy(totalEnergy);
      await storage.setBool('unlocked_santa_wax_frame', true);

      return totalEnergy;
    } catch (e) {
      debugPrint('BackendService claimPendingSantaRewards error: $e');
      return 0;
    }
  }
}
