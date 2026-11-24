import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:scratcher/scratcher.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/season/season_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/zodiac_calculator.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/notification_service.dart';
import '../../../services/storage_service.dart';
import '../../home_menu/presentation/birth_date_dialog.dart';
import '../logic/daily_content_provider.dart';

class DailyRitualModal extends StatefulWidget {
  final int initialTabIndex; // 0 = «Карта дня», 1 = «Голос Звезд»

  const DailyRitualModal({super.key, this.initialTabIndex = 0});

  @override
  State<DailyRitualModal> createState() => _DailyRitualModalState();
}

class _DailyRitualModalState extends State<DailyRitualModal> {
  late int _activeTab;
  final GlobalKey _shareCardKey = GlobalKey();
  final GlobalKey<ScratcherState> _scratcherKey = GlobalKey<ScratcherState>();

  String _affirmationText = '';
  bool _isAffirmationScratched = false;
  bool _isScratchSoundPlaying = false;

  ZodiacSign? _userSign;
  ZodiacSign? _viewedSign;
  String _zodiacText = '';
  bool _isLoading = true;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTabIndex;
    _loadData();
  }

  Future<void> _loadData() async {
    final storage = StorageService();
    _isAffirmationScratched = storage.isRitualOpenedToday('affirmation');
    _affirmationText = await DailyContentProvider.getTodayAffirmation();

    _userSign = ZodiacCalculator.fromKey(storage.getString('user_zodiac_key'));
    _viewedSign = _userSign;

    if (_viewedSign != null) {
      _zodiacText = await DailyContentProvider.getTodayZodiacForecast(
        _viewedSign!,
      );
      if (_activeTab == 1) {
        await NotificationService().markRitualCompletedToday('zodiac');
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);

      // Если карта дня сегодня уже открывалась — сразу показываем текст без повторного стирания
      if (_isAffirmationScratched) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scratcherKey.currentState?.reveal(duration: Duration.zero);
        });
      }
    }
  }

  Future<void> _switchTab(int index) async {
    if (_activeTab == index) return;
    await AudioService().playSfx('sfx/sfx_tap.mp3');

    if (index == 1 && _userSign == null) {
      if (!mounted) return;
      final selected = await showModalBottomSheet<ZodiacSign>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const BirthDateDialog(),
      );
      if (selected == null) return;
      _userSign = selected;
      _viewedSign = selected;
      _zodiacText = await DailyContentProvider.getTodayZodiacForecast(selected);
    }

    if (index == 1 && _viewedSign != null) {
      await NotificationService().markRitualCompletedToday('zodiac');
    }

    if (mounted) {
      setState(() => _activeTab = index);
    }
  }

  /// Завершение стирания скретч-карты «Карта дня»
  Future<void> _onAffirmationRevealed() async {
    if (_isAffirmationScratched) return;
    setState(() => _isAffirmationScratched = true);

    await AudioService().playSfx('sfx/sfx_merge.mp3');
    AudioService().triggerMediumHaptic();

    // Начисляем +15 энергии и отменяем дневной пуш на сегодня
    await StorageService().addEnergy(15);
    await NotificationService().markRitualCompletedToday('affirmation');

    // Мягкий запрос разрешения на пуши (10:00 и 12:00) после первой карты
    final storage = StorageService();
    if (!storage.getBool('push_prompt_shown')) {
      await storage.setBool('push_prompt_shown', true);
      await NotificationService().requestPermissions();
      await PlatformService.instance.requestNotificationsPermission();
    }
  }

  /// Просмотр прогноза для близкого человека за рекламу (Rewarded Video)
  /// Просмотр прогноза для близкого человека за рекламу (Rewarded Video)
  Future<void> _watchAdForOtherSign() async {
    await AudioService().playSfx('sfx/sfx_tap.mp3');
    final rewarded =
        await PlatformService.instance.showRewardedAdWithAudioGuard();
    if (!rewarded || !mounted) return;

    final chosen = await showModalBottomSheet<ZodiacSign>(
      context: context,
      backgroundColor: AppColors.creamBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).padding.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Выбери знак близкого человека',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontSize: 19),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: ZodiacSign.values.map((sign) {
                return ActionChip(
                  avatar: Text(sign.symbol),
                  label: Text(
                    sign.russianName,
                    style: const TextStyle(fontSize: 13),
                  ),
                  backgroundColor: AppColors.champagne.withValues(alpha: 0.4),
                  onPressed: () => Navigator.of(ctx).pop(sign),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );

    if (chosen != null) {
      final forecast = await DailyContentProvider.getTodayZodiacForecast(
        chosen,
        isGuestSign: true,
      );
      if (mounted) {
        setState(() {
          _viewedSign = chosen;
          _zodiacText = forecast;
        });
      }
    }
  }

  /// Захват карточки через RepaintBoundary и отправка в Сторис ВК
  Future<void> _shareCurrentCardToStories() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    await AudioService().playSfx('sfx/sfx_polaroid.mp3');

    try {
      final boundary = _shareCardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) return;

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final String userId = StorageService().guestUserId;
      final String refUrl = 'https://vk.com';

      await PlatformService.instance.shareToStories(
        imageBytes: pngBytes,
        referralLink: refUrl,
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isNy = SeasonManager().isNewYearActive();
    final double bottomInset = MediaQuery.of(context).padding.bottom;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          height:
              (MediaQuery.of(context).size.height * 0.86).clamp(480.0, 680.0),
          padding: EdgeInsets.fromLTRB(18, 12, 18, bottomInset + 14),
          decoration: BoxDecoration(
            color: AppColors.creamBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                color: AppColors.matteGold.withValues(alpha: 0.65),
                width: 1.5,
              ),
            ),
          ),
          child: Column(
            children: [
              // Полоска закрытия
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.champagne,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),

              // Переключатель 2 вкладок: «Карта дня» и «Голос Звезд»
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.champagne.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.matteGold.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    _TabPill(
                      title: 'Карта дня ✉️',
                      isSelected: _activeTab == 0,
                      onTap: () => _switchTab(0),
                    ),
                    _TabPill(
                      title: 'Голос Звезд ✨',
                      isSelected: _activeTab == 1,
                      onTap: () => _switchTab(1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Контент активной вкладки
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _activeTab == 0
                        ? _buildAffirmationTab(isNy)
                        : _buildZodiacTab(isNy),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ВКЛАДКА 1: Скретч-карта «Карта дня» (Аффирмация)
  Widget _buildAffirmationTab(bool isNy) {
    return Column(
      children: [
        Text(
          _isAffirmationScratched
              ? 'Твоё послание на сегодня'
              : 'Сотри золотой слой пальцем ✨',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: 22.sp.clamp(19.0, 24.0),
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          _isAffirmationScratched
              ? 'Награда +15 энергии получена'
              : 'Открой аффирмацию дня и получи +15 энергии',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),

        // Карточка со стираемым слоем (оборачивается в RepaintBoundary для шеринга)
        Expanded(
          child: RepaintBoundary(
            key: _activeTab == 0 ? _shareCardKey : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Scratcher(
                key: _scratcherKey,
                brushSize: 38,
                threshold: 45,
                image: Image.asset(
                  AppAssets.scratchCardCover,
                  fit: BoxFit.cover,
                ),
                onChange: (value) {
                  if (!_isScratchSoundPlaying && value > 2 && value < 45) {
                    _isScratchSoundPlaying = true;
                    AudioService().playSfx('sfx/sfx_scratch.mp3');
                  }
                },
                onThreshold: () {
                  _scratcherKey.currentState?.reveal(
                    duration: const Duration(milliseconds: 400),
                  );
                  _onAffirmationRevealed();
                },
                child: _buildBeautifulCardCanvas(
                  isNy: isNy,
                  headerBadge: isNy ? 'КАРТА МЕЧТЫ 2027' : 'АФФИРМАЦИЯ ДНЯ',
                  mainText: _affirmationText,
                  footerText: 'Секрет Желаний',
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Кнопка выгрузки в Сторис (активна после стирания слоя)
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _isAffirmationScratched && !_isSharing
                ? _shareCurrentCardToStories
                : null,
            icon: SvgPicture.asset(
              AppAssets.icShareStory,
              width: 20,
              height: 26,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _isAffirmationScratched
                    ? 'Опубликовать в Сторис ✨'
                    : 'Сотри карту, чтобы опубликовать',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 15),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// ВКЛАДКА 2: Карточка «Голос Звезд» (Прогноз по знаку зодиака)
  Widget _buildZodiacTab(bool isNy) {
    final sign = _viewedSign ?? ZodiacSign.leo;

    return Column(
      children: [
        Expanded(
          child: RepaintBoundary(
            key: _activeTab == 1 ? _shareCardKey : null,
            child: _buildBeautifulCardCanvas(
              isNy: isNy,
              headerBadge:
                  '${sign.russianName.toUpperCase()} • ${sign.element.title.toUpperCase()}',
              topIcon: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isNy
                      ? Colors.white.withValues(alpha: 0.08)
                      : AppColors.champagne.withValues(alpha: 0.35),
                  border: Border.all(
                    color: AppColors.matteGold.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                ),
                child: SvgPicture.asset(sign.iconPath, width: 44, height: 58),
              ),
              mainText: _zodiacText,
              footerText: 'Голос Звезд • Секрет Желаний 2027',
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Кнопка выгрузки гороскопа в Сторис ВК
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _isSharing ? null : _shareCurrentCardToStories,
            icon: SvgPicture.asset(
              AppAssets.icShareStory,
              width: 20,
              height: 26,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Опубликовать в Сторис ✨',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 15),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Дополнительный монетизационный крючок: прогноз для близкого за рекламу
        TextButton(
          onPressed: _watchAdForOtherSign,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '🎬 Узнать совет звезд для подруги или любимого',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepGold,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
            ),
          ),
        ),
      ],
    );
  }

  /// Эстетичный холст карточки в стиле «Тихая роскошь» (идеально для 9:16 сторис)
  Widget _buildBeautifulCardCanvas({
    required bool isNy,
    required String headerBadge,
    Widget? topIcon,
    required String mainText,
    required String footerText,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient:
            isNy ? AppColors.nyEmeraldGradient : AppColors.classicCardGradient,
        border: Border.all(color: AppTheme.matteGold, width: 1.6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.matteGold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.matteGold.withValues(alpha: 0.5),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                headerBadge,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                      color: isNy ? AppTheme.champagne : AppTheme.deepGold,
                    ),
              ),
            ),
          ),
          if (topIcon != null) ...[const SizedBox(height: 10), topIcon],
          const SizedBox(height: 10),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '«$mainText»',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontSize: 19.sp.clamp(16.0, 21.0),
                          height: 1.38,
                          color: isNy ? Colors.white : AppColors.darkEspresso,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Divider(
                color: AppColors.matteGold.withValues(alpha: 0.4),
                indent: 36,
                endIndent: 36,
              ),
              const SizedBox(height: 4),
              Text(
                footerText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 11,
                      color: isNy
                          ? AppColors.champagne.withValues(alpha: 0.85)
                          : AppTheme.softTaupe,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabPill({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.matteGold : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppTheme.darkEspresso,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
