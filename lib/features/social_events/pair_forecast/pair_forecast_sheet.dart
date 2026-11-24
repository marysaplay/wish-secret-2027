import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/zodiac_calculator.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';

class PairForecastSheet extends StatefulWidget {
  const PairForecastSheet({super.key});

  @override
  State<PairForecastSheet> createState() => _PairForecastSheetState();
}

class _PairForecastSheetState extends State<PairForecastSheet> {
  final GlobalKey _pairCardKey = GlobalKey();

  late ZodiacSign _mySign;
  ZodiacSign _partnerSign = ZodiacSign.libra;
  bool _isForFriend = true; // true = Для подруг, false = Для пары
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _mySign = ZodiacCalculator.fromKey(
          StorageService().getString('user_zodiac_key'),
        ) ??
        ZodiacSign.leo;
  }

  /// Расчет процента гармонии на 2027 год по стихиям знаков
  int get _harmonyPercent {
    if (_mySign == _partnerSign) return 98;
    if (_mySign.element == _partnerSign.element) return 96;
    final pair = {_mySign.element, _partnerSign.element};
    if (pair.contains(ZodiacElement.fire) && pair.contains(ZodiacElement.air)) {
      return 94;
    }
    if (pair.contains(ZodiacElement.earth) &&
        pair.contains(ZodiacElement.water)) {
      return 95;
    }
    return 91;
  }

  String get _pairFocusSector {
    if (_isForFriend) {
      return 'Общий фокус 2027: совместные путешествия, красивые бранчи, поддержка смелых идей и исполнение желаний в лёгкости ✨';
    }
    return 'Общий фокус 2027: глубокое доверие, уютный дом, романтические поездки и приумножение общего достатка 💫';
  }

  Future<void> _sharePairCardToStories() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    await AudioService().playSfx('sfx/sfx_polaroid.mp3');

    try {
      final boundary = _pairCardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) return;

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final userId = StorageService().guestUserId;
      final link = 'https://vk.com';

      await PlatformService.instance.shareToStories(
        imageBytes: pngBytes,
        referralLink: link,
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compatibilityText = ZodiacCalculator.getPairCompatibilityHint(
      _mySign,
      _partnerSign,
    );

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      padding: EdgeInsets.only(
        top: 12,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: BoxDecoration(
        color: AppTheme.creamBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: AppTheme.matteGold.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.champagne,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 10),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Карта совпадения 2027 ✨',
              maxLines: 1,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 22.sp.clamp(20.0, 25.0),
                  ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Проверь вашу звездную гармонию на новый год',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),

          // Переключатель режима: Подруги или Пара
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.champagne.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.matteGold.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                _PairModeTab(
                  title: 'Для подруг 🥂',
                  isSelected: _isForFriend,
                  onTap: () {
                    AudioService().playSfx('sfx/sfx_tap.mp3');
                    setState(() => _isForFriend = true);
                  },
                ),
                _PairModeTab(
                  title: 'Для пары ❤️',
                  isSelected: !_isForFriend,
                  onTap: () {
                    AudioService().playSfx('sfx/sfx_tap.mp3');
                    setState(() => _isForFriend = false);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Горизонтальный выбор знака зодиака подруги или партнера
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: ZodiacSign.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final sign = ZodiacSign.values[index];
                final selected = sign == _partnerSign;
                return ChoiceChip(
                  label: Text('${sign.symbol} ${sign.russianName}'),
                  selected: selected,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  selectedColor: AppTheme.matteGold.withValues(alpha: 0.25),
                  backgroundColor: Colors.white.withValues(alpha: 0.8),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: AppTheme.darkEspresso,
                  ),
                  onSelected: (_) {
                    AudioService().playSfx('sfx/sfx_tap.mp3');
                    setState(() => _partnerSign = sign);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          // КАРТОЧКА ДЛЯ ЭКСПОРТА В СТОРИС (RepaintBoundary)
          Expanded(
            child: RepaintBoundary(
              key: _pairCardKey,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1B3B2B), Color(0xFF2B543E)],
                  ),
                  border: Border.all(color: AppTheme.matteGold, width: 1.6),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _isForFriend
                            ? 'ЗВЕЗДНЫЙ СОЮЗ ПОДРУГ 2027'
                            : 'КАРТА ЛЮБВИ И ГАРМОНИИ 2027',
                        style: const TextStyle(
                          color: AppTheme.champagne,
                          fontSize: 11,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    // Два созвездия рядом и процент гармонии
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: _SignBadgeColumn(
                            sign: _mySign,
                            label: 'Твой знак',
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Column(
                            children: [
                              Text(
                                '$_harmonyPercent%',
                                style: Theme.of(context)
                                    .textTheme
                                    .displayLarge
                                    ?.copyWith(
                                      color: AppTheme.matteGold,
                                      fontSize: 30.sp.clamp(26.0, 34.0),
                                    ),
                              ),
                              const Text(
                                'гармонии',
                                style: TextStyle(
                                  color: AppTheme.champagne,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _SignBadgeColumn(
                            sign: _partnerSign,
                            label: _isForFriend ? 'Подруга' : 'Партнер',
                          ),
                        ),
                      ],
                    ),

                    // Астрологическое описание совместимости с прокруткой при длинном тексте
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                compatibilityText,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontSize: 16.sp.clamp(14.0, 18.0),
                                      height: 1.3,
                                    ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppTheme.matteGold
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  _pairFocusSector,
                                  style: const TextStyle(
                                    color: AppTheme.creamBackground,
                                    fontSize: 12,
                                    height: 1.35,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    Text(
                      'Секрет Желаний • Карта желаний 2027',
                      style: TextStyle(
                        color: AppTheme.champagne.withValues(alpha: 0.8),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Кнопка отправки в Сторис ВК
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSharing ? null : _sharePairCardToStories,
              icon: SvgPicture.asset(
                'assets/ui/settings/ic_share_story.svg',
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
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(fontSize: 15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignBadgeColumn extends StatelessWidget {
  final ZodiacSign sign;
  final String label;

  const _SignBadgeColumn({required this.sign, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.1),
            border: Border.all(color: AppTheme.matteGold, width: 1.2),
          ),
          child: SvgPicture.asset(sign.iconPath, width: 30, height: 38),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            sign.russianName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: AppTheme.champagne.withValues(alpha: 0.8),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _PairModeTab extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _PairModeTab({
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
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.matteGold : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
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
