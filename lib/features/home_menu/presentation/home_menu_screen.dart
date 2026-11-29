import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/router/app_router.dart';
import '../../../core/season/season_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/zodiac_calculator.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';
import '../../settings/presentation/settings_bottom_sheet.dart';
import '../../social_events/secret_santa/santa_promo_dialog.dart';
import '../../social_events/secret_santa/santa_scheduler.dart';
import '../widgets/daily_ritual_badges.dart';
import 'birth_date_dialog.dart';

class HomeMenuScreen extends StatefulWidget {
  const HomeMenuScreen({super.key});

  @override
  State<HomeMenuScreen> createState() => _HomeMenuScreenState();
}

class _HomeMenuScreenState extends State<HomeMenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  ZodiacSign? _userZodiac;
  bool _isCardOpenedToday = false;
  bool _isZodiacOpenedToday = false;

  @override
  void initState() {
    super.initState();

    // Плавная пульсация главной кнопки и непрочитанных ритуалов
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _refreshState();

    // Проверяем после отрисовки экрана, нужно ли показать ежедневный анонс «Тайного Санты»
    // и параллельно в фоне прогреваем кэш самых тяжёлых рамок и фонов доски
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheBoardAssets();
      _checkSantaDailyBanner();
    });
  }

  void _precacheBoardAssets() {
    if (!mounted) return;
    const paths = [
      'assets/images/frames/frame_ny_wax.webp',
      'assets/images/frames/frame_ny_pine.webp',
      'assets/images/frames/frame_prem_cashmere.webp',
      'assets/images/frames/frame_ny_lights.webp',
      'assets/images/frames/frame_ny_frost.webp',
      AppAssets.boardBaseLinen,
      AppAssets.boardNyEmerald,
    ];
    for (final path in paths) {
      precacheImage(AssetImage(path), context).catchError((_) {});
    }
  }

  void _refreshState() {
    final storage = StorageService();
    setState(() {
      _userZodiac = ZodiacCalculator.fromKey(
        storage.getString('user_zodiac_key'),
      );
      _isCardOpenedToday = storage.isRitualOpenedToday('affirmation');
      _isZodiacOpenedToday = storage.isRitualOpenedToday('zodiac');
    });
  }

  Future<void> _checkSantaDailyBanner() async {
    if (!mounted) return;

    // 1. Сначала проверяем, не перешёл ли игрок по секретной ссылке от Тайного Санты
    final uriParams = Uri.base.queryParameters;
    final String? incomingGift =
        uriParams['santaItem'] ?? uriParams['santaGift'];
    if (incomingGift != null && incomingGift.isNotEmpty) {
      final String senderUuid = uriParams['refId'] ?? uriParams['ref'] ?? '';
      final bool isForHim = uriParams['toHim'] != 'false';
      await SantaScheduler.handleIncomingSantaLink(
        context: context,
        senderUuid: senderUuid,
        giftItemId: incomingGift,
        isForHim: isForHim,
      );
      return;
    }

    // 2. Иначе показываем ежедневный промо-баннер Санты (1–20 декабря, 1 раз в сутки)
    if (SeasonManager().shouldShowSantaEntryPopup() && mounted) {
      await StorageService().markSantaBannerShownToday();
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (_) => const SantaPromoDialog(),
      );
    }
  }

  /// Неблокирующий запуск звука и музыки, чтобы iOS Safari / WKWebView не тормозил переход
  void _triggerAudioSafe(String sfxPath) {
    unawaited(() async {
      try {
        await AudioService().startBgm();
        await AudioService().playSfx(sfxPath);
      } catch (e) {
        debugPrint('HomeMenu audio warning: $e');
      }
    }());
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _onTapDailyCard() {
    _triggerAudioSafe('sfx/sfx_tap.mp3');
    if (!mounted) return;
    AppRouter.openDailyRitual(initialTab: 0); // Вкладка «Карта дня»
  }

  void _onTapZodiac() async {
    _triggerAudioSafe('sfx/sfx_tap.mp3');
    if (!mounted) return;

    // Если дата рождения еще не введена — открываем онбординг выбора даты
    if (_userZodiac == null) {
      final selected = await showModalBottomSheet<ZodiacSign>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const BirthDateDialog(),
      );
      if (selected != null && mounted) {
        _refreshState();
        AppRouter.openDailyRitual(initialTab: 1);
      }
      return;
    }

    AppRouter.openDailyRitual(initialTab: 1); // Вкладка «Голос Звезд»
  }

  void _openSettings() async {
    _triggerAudioSafe('sfx/sfx_tap.mp3');
    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SettingsBottomSheet(),
    );
    if (mounted) {
      _refreshState();
    }
  }

  void _enterGame() {
    _triggerAudioSafe('sfx/sfx_merge.mp3');
    if (!mounted) return;
    context.go('/board');
  }

  @override
  Widget build(BuildContext context) {
    final bool isNy = SeasonManager().isNewYearActive();
    final EdgeInsets platformInsets =
        PlatformService.instance.getPlatformInsets();

    final String bgAsset =
        isNy ? AppAssets.boardNyEmerald : AppAssets.boardBaseLinen;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Фоновая текстура доски с безопасным градиентом-заглушкой
          Image.asset(
            bgAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: BoxDecoration(
                gradient: isNy
                    ? AppColors.nyEmeraldGradient
                    : AppColors.classicCardGradient,
              ),
            ),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: Container(
              color: AppColors.creamBackground.withValues(
                alpha: isNy ? 0.14 : 0.35,
              ),
            ),
          ),

          // 2. Основной интерфейс с учетом SafeArea и шторки ВК
          SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                top: platformInsets.top + 10,
                left: 16,
                right: 16,
                bottom: 20,
              ),
              child: Column(
                children: [
                  // ВЕРХНЯЯ ПАНЕЛЬ: Симметричная пара бейджей ритуалов + шестеренка настроек
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Кнопка 1: «Карта дня» (Аффирмации)
                      Expanded(
                        child: DailyAffirmationBadge(
                          isOpenedToday: _isCardOpenedToday,
                          pulseAnimation: _pulseAnimation,
                          onTap: _onTapDailyCard,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Кнопка 2: «Голос Звезд» (Золотой медальон + созвездие)
                      Expanded(
                        child: ZodiacVoiceBadge(
                          zodiacSign: _userZodiac,
                          isOpenedToday: _isZodiacOpenedToday,
                          pulseAnimation: _pulseAnimation,
                          onTap: _onTapZodiac,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Кнопка настроек («Атмосфера и звук»)
                      GestureDetector(
                        onTap: _openSettings,
                        child: AppTheme.buildGlassCard(
                          padding: const EdgeInsets.all(10),
                          borderRadius: 16,
                          child: SvgPicture.asset(
                            AppAssets.icGear,
                            width: 24,
                            height: 30,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Spacer(flex: 2),

                  // ЦЕНТРАЛЬНАЯ ЗОНА: Золотой логотип (с fallback-эмблемой) и заголовок сезона
                  Image.asset(
                    AppAssets.logoGold,
                    width: 220,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            AppColors.creamBackground.withValues(alpha: 0.18),
                        border: Border.all(
                          color: AppColors.matteGold,
                          width: 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.matteGold.withValues(alpha: 0.25),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        size: 42,
                        color: AppColors.matteGold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Секрет Желаний',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontSize: 34.sp.clamp(28.0, 38.0),
                          color: isNy ? Colors.white : AppColors.darkEspresso,
                          shadows: isNy
                              ? [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 12,
                                  ),
                                ]
                              : null,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.creamBackground.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.matteGold.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Text(
                      isNy
                          ? '✨ Новогодняя карта мечты 2027 ✨'
                          : 'Твоя карта желаний 2027',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.darkEspresso,
                            fontWeight: FontWeight.w500,
                            fontSize: 13.sp.clamp(12.0, 15.0),
                          ),
                    ),
                  ),

                  const Spacer(flex: 3),

                  // НИЖНЯЯ ЗОНА: Главная пульсирующая кнопка входа на доску
                  ScaleTransition(
                    scale: _pulseAnimation,
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _enterGame,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Продолжить путь ✨',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(fontSize: 17),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Статус синхронизации профиля (VK ID / Гость)
                  Text(
                    'Твоя доска и мечты бережно сохранены',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isNy
                              ? Colors.white.withValues(alpha: 0.85)
                              : AppColors.softTaupe,
                          fontSize: 12,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
