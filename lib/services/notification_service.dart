import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/router/app_router.dart';
import '../core/season/season_manager.dart';
import 'storage_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const int _zodiacNotificationId = 1001; // 10:00 — «Голос Звезд»
  static const int _dailyCardNotificationId = 1002; // 12:00 — «Карта дня»

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized || kIsWeb) return;

    // Инициализация локального часового пояса устройства
    tz.initializeTimeZones();
    final tzInfo = await FlutterTimezone.getLocalTimezone();
    final String currentTimeZone = tzInfo.identifier;
    tz.setLocalLocation(tz.getLocation(currentTimeZone));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false, // Запрашиваем мягко после первой карты
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _isInitialized = true;

    // Обновляем расписание при запуске приложения
    await rescheduleAll();
  }

  /// Обработка нажатия на пуш-уведомление (переход в нужную вкладку)
  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == 'open_zodiac') {
      AppRouter.openDailyRitual(initialTab: 1); // Вкладка «Голос Звезд»
    } else if (payload == 'open_affirmation') {
      AppRouter.openDailyRitual(initialTab: 0); // Вкладка «Карта дня»
    }
  }

  /// Мягкий запрос разрешения на уведомления после первого ритуала
  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;

    bool granted = false;
    final androidImpl = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      granted = await androidImpl.requestNotificationsPermission() ?? false;
    }

    final iosImpl = _notifications.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosImpl != null) {
      granted = await iosImpl.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    if (granted) {
      await StorageService().setBool('push_zodiac_10_enabled', true);
      await StorageService().setBool('push_card_12_enabled', true);
      await rescheduleAll();
    }
    return granted;
  }

  /// Перепланирование обоих уведомлений (10:00 и 12:00)
  Future<void> rescheduleAll() async {
    if (kIsWeb || !_isInitialized) return;

    final storage = StorageService();
    final bool zodiacEnabled = storage.getBool(
      'push_zodiac_10_enabled',
      defaultValue: true,
    );
    final bool cardEnabled = storage.getBool(
      'push_card_12_enabled',
      defaultValue: true,
    );
    final String? zodiacName = storage.getString('user_zodiac_name');

    // 1. Уведомление в 10:00 — «Голос Звезд» (только если указана дата рождения)
    await _notifications.cancel(_zodiacNotificationId);
    if (zodiacEnabled && zodiacName != null && zodiacName.isNotEmpty) {
      final pushContent = await _pickRandomZodiacPush(zodiacName);
      final bool openedToday = storage.isRitualOpenedToday('zodiac');

      await _scheduleDailyAt(
        id: _zodiacNotificationId,
        hour: 10,
        minute: 0,
        title: pushContent['title']!,
        body: pushContent['body']!,
        payload: 'open_zodiac',
        skipToday: openedToday,
      );
    }

    // 2. Уведомление в 12:00 — «Карта дня» (Аффирмация)
    await _notifications.cancel(_dailyCardNotificationId);
    if (cardEnabled) {
      final bool isNy = SeasonManager().isNewYearActive();
      final bool openedToday = storage.isRitualOpenedToday('affirmation');

      await _scheduleDailyAt(
        id: _dailyCardNotificationId,
        hour: 12,
        minute: 0,
        title: isNy
            ? 'Волшебное послание на 2027 год ✨'
            : 'Твоя Карта дня готова ✨',
        body: isNy
            ? 'Сделай паузу на пару минут. Сотри защитный слой и получи праздничную аффирмацию.'
            : 'Сделай глубокий вдох. Узнай, какая мысль поддержит тебя и притянет удачу сегодня.',
        payload: 'open_affirmation',
        skipToday: openedToday,
      );
    }
  }

  /// Вызывает игрок, когда открыл карту сегодня (переносит пуш на завтра)
  Future<void> markRitualCompletedToday(String type) async {
    await StorageService().markRitualOpenedToday(type);
    await rescheduleAll();
  }

  /// Выбирает случайный шаблон из 21 текста в assets/data/zodiac_pushes.json
  Future<Map<String, String>> _pickRandomZodiacPush(String zodiacName) async {
    try {
      final rawJson = await rootBundle.loadString(
        'assets/data/zodiac_pushes.json',
      );
      final Map<String, dynamic> data = jsonDecode(rawJson);
      final bool isNy = SeasonManager().isNewYearActive();
      final List<dynamic> list = isNy ? data['new_year'] : data['base'];

      final item = list[Random().nextInt(list.length)];
      final title = (item['title'] as String).replaceAll(
        '{zodiac}',
        zodiacName,
      );
      final body = (item['body'] as String).replaceAll('{zodiac}', zodiacName);

      return {'title': title, 'body': body};
    } catch (_) {
      return {
        'title': '$zodiacName: твой Голос Звезд ✨',
        'body':
            'Узнай, на чем сфокусироваться сегодня, чтобы притянуть удачу и гармонию.',
      };
    }
  }

  Future<void> _scheduleDailyAt({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required String payload,
    required bool skipToday,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Если время уже прошло сегодня или игрок уже открыл карту сегодня — ставим на завтра
    if (scheduledDate.isBefore(now) || skipToday) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_rituals_channel',
        'Ежедневные послания и астропрогноз',
        channelDescription: 'Утренний Голос Звезд в 10:00 и Карта дня в 12:00',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );
  }
}
