import 'dart:typed_data';
import '../../../core/layout/safe_zone_calculator.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router/app_router.dart';
import '../models/board_snapshot_data.dart';
import '../../../core/season/season_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/zodiac_calculator.dart';
import '../../../core/widgets/safe_asset_image.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';
import '../../social_events/pair_forecast/pair_forecast_sheet.dart';
import '../../social_events/secret_santa/santa_send_sheet.dart';
import '../widgets/polaroid_photo_widget.dart';
import '../../social_events/secret_santa/santa_scheduler.dart';

const Color _burgundyAccent = Color(0xFF7B2430);

class BoardStickerItem {
  final String id;
  final String assetPath;
  double relX;
  double relY;
  double rotation;
  double scale;

  BoardStickerItem({
    required this.id,
    required this.assetPath,
    required this.relX,
    required this.relY,
    this.rotation = 0.0,
    this.scale = 1.0,
  });
}

class BoardUserPhotoItem {
  final String id;
  final String? localPath;
  final Uint8List? webBytes;
  String frameAsset;
  PhotoColorPreset filter;
  double relX;
  double relY;
  double rotation;
  double scale;

  BoardUserPhotoItem({
    required this.id,
    this.localPath,
    this.webBytes,
    required this.frameAsset,
    this.filter = PhotoColorPreset.warmGold,
    required this.relX,
    required this.relY,
    this.rotation = -0.04,
    this.scale = 1.0,
  });
}

class _WishAlbumEntry {
  final String title;
  final String assetPath;
  final bool isUnlocked;
  final int stardustCost;
  final String lockHint;

  const _WishAlbumEntry({
    required this.title,
    required this.assetPath,
    required this.isUnlocked,
    this.stardustCost = 0,
    this.lockHint = '',
  });
}

class VisionBoardScreen extends StatefulWidget {
  final int? autoOpenRitualTab;
  final String? incomingSantaGiftId;
  final String? incomingRefUserId;

  const VisionBoardScreen({
    super.key,
    this.autoOpenRitualTab,
    this.incomingSantaGiftId,
    this.incomingRefUserId,
  });

  @override
  State<VisionBoardScreen> createState() => _VisionBoardScreenState();
}

class _VisionBoardScreenState extends State<VisionBoardScreen> {
  static final List<BoardUserPhotoItem> _sessionPhotosCache = [];
  static List<BoardStickerItem>? _sessionStickersCache;

  final StorageService _storage = StorageService();
  final ImagePicker _picker = ImagePicker();

  bool _isDeleteMode = false;
  late String _selectedBoardBg;

  void _syncBoardSessionState() {
    _sessionPhotosCache
      ..clear()
      ..addAll(_userPhotos);
    _sessionStickersCache = List<BoardStickerItem>.from(_stickers);
  }

  final List<BoardStickerItem> _stickers = [
    BoardStickerItem(
      id: 'st_1',
      assetPath: 'assets/images/stickers/trv_passport.webp',
      relX: 0.12,
      relY: 0.27,
      rotation: -0.06,
    ),
    BoardStickerItem(
      id: 'st_2',
      assetPath: 'assets/images/stickers/hom_peonies.webp',
      relX: 0.62,
      relY: 0.28,
      rotation: 0.05,
    ),
    BoardStickerItem(
      id: 'st_3',
      assetPath: 'assets/images/stickers/fin_card.webp',
      relX: 0.37,
      relY: 0.43,
      rotation: -0.02,
    ),
    BoardStickerItem(
      id: 'st_4',
      assetPath: 'assets/images/stickers/hom_candle.webp',
      relX: 0.14,
      relY: 0.59,
      rotation: 0.04,
    ),
    BoardStickerItem(
      id: 'st_5',
      assetPath: 'assets/images/stickers/lov_perfume.webp',
      relX: 0.60,
      relY: 0.58,
      rotation: -0.04,
    ),
  ];

  final List<BoardUserPhotoItem> _userPhotos = [];

  @override
  void initState() {
    super.initState();

    if (_sessionStickersCache != null) {
      _stickers
        ..clear()
        ..addAll(_sessionStickersCache!);
    } else {
      _sessionStickersCache = List<BoardStickerItem>.from(_stickers);
    }

    if (_sessionPhotosCache.isNotEmpty) {
      _userPhotos
        ..clear()
        ..addAll(_sessionPhotosCache);
    }

    final savedBg = _storage.getString('selected_board_bg');
    if (savedBg != null && savedBg.isNotEmpty) {
      _selectedBoardBg = savedBg;
    } else {
      _selectedBoardBg = SeasonManager().isNewYearActive()
          ? 'assets/images/boards/board_ny_emerald.webp'
          : 'assets/images/boards/board_base_linen.webp';
    }

    if (widget.autoOpenRitualTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppRouter.openDailyRitual(initialTab: widget.autoOpenRitualTab!);
      });
    }

    // Обработка входящей секретной открытки от «Тайного Санты»
    if (widget.incomingSantaGiftId != null &&
        widget.incomingSantaGiftId!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final bool isForHim = Uri.base.queryParameters['toHim'] != 'false';
        SantaScheduler.handleIncomingSantaLink(
          context: context,
          senderUuid: widget.incomingRefUserId ?? '',
          giftItemId: widget.incomingSantaGiftId!,
          isForHim: isForHim,
        );
      });
    }
  }

    /// Загрузка личного фото с проверкой лимита слотов (_storage.maxPhotoSlots)
  Future<void> _onAddPersonalPhoto() async {
    if (_isDeleteMode) {
      setState(() => _isDeleteMode = false);
    }

    if (_userPhotos.length >= _storage.maxPhotoSlots) {
      AudioService().playSfx('sfx/sfx_tap.mp3');
      if (!mounted) return;
      _showPhotoLimitPaywall();
      return;
    }

    // Без await перед pickImage — иначе iOS Safari блокирует/сбрасывает выбор файла
    AudioService().playSfx('sfx/sfx_tap.mp3');

    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
    } catch (_) {
      return;
    }
    if (picked == null) return;

    String? finalPath = kIsWeb ? null : picked.path;
    Uint8List? finalBytes;
    try {
      finalBytes = await picked.readAsBytes();
    } catch (_) {
      return;
    }
    if (finalBytes.isEmpty) return;

    if (!kIsWeb) {
      try {
        final cropped = await ImageCropper().cropImage(
          sourcePath: picked.path,
          aspectRatio: const CropAspectRatio(ratioX: 3, ratioY: 4),
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Кадрировать фото',
              toolbarColor: AppTheme.creamBackground,
              toolbarWidgetColor: AppTheme.darkEspresso,
              lockAspectRatio: true,
            ),
            IOSUiSettings(
              title: 'Кадрировать фото',
              aspectRatioLockEnabled: true,
            ),
          ],
        );

        if (cropped != null) {
          finalPath = cropped.path;
          finalBytes = await cropped.readAsBytes();
        }
      } catch (_) {}
    }

    AudioService().playSfx('sfx/sfx_polaroid.mp3');
    final bool isNy = SeasonManager().isNewYearActive();

    if (!mounted) return;
    setState(() {
      _userPhotos.add(
        BoardUserPhotoItem(
          id: 'photo_${DateTime.now().millisecondsSinceEpoch}',
          localPath: finalPath,
          webBytes: finalBytes,
          frameAsset: isNy
              ? 'assets/images/frames/frame_ny_frost.webp'
              : 'assets/images/frames/frame_base_polaroid.webp',
          relX: 0.36,
          relY: 0.42,
          rotation: (_userPhotos.length.isEven) ? -0.04 : 0.04,
        ),
      );
      _syncBoardSessionState();
    });
  }


  /// Мягкий пейволл при достижении лимита личных фото
  void _showPhotoLimitPaywall() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.creamBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppTheme.matteGold),
        ),
        title: Text(
          'Лимит личных фото (${_storage.maxPhotoSlots} из ${_storage.maxPhotoSlots})',
          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontSize: 19),
        ),
        content: Text(
          'Расширь пространство своей мечты! В разделе «Бонусы и декор» можно открыть до 15 фото, премиум-рамки и убрать логотип при сохранении обоев ✨',
          style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(fontSize: 14),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () {
                    AudioService().playSfx('sfx/sfx_tap.mp3');
                    Navigator.of(ctx).pop();
                  },
                  child: const Text(
                    'Позже',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.deepGold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    AudioService().playSfx('sfx/sfx_tap.mp3');
                    Navigator.of(ctx).pop();
                    context.push('/shop');
                  },
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Открыть Покупки',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Окно смены рамки, фильтра, размера и удаления снимка
  void _openPhotoCustomizer(BoardUserPhotoItem photo) {
    final bool isNy = SeasonManager().isNewYearActive();
    final bool hasNyPass = _storage.getBool('ny_season_pass_owned');
    final bool canUseFrameless = _storage.maxPhotoSlots >= 9;

    final List<String> frames = [
      // === 5 БАЗОВЫХ РАМОК ===
      'assets/images/frames/frame_base_polaroid.webp',
      'assets/images/frames/frame_base_tape.webp',
      'assets/images/frames/frame_base_paper.webp',
      'assets/images/frames/frame_base_gold.webp',
      'assets/images/frames/frame_base_floral.webp',

      // === 4 НОВОГОДНИЕ РАМКИ ===
      if (isNy || hasNyPass) ...[
        'assets/images/frames/frame_ny_frost.webp',
        'assets/images/frames/frame_ny_pine.webp',
        'assets/images/frames/frame_ny_wax.webp',
      ],
      if (hasNyPass) 'assets/images/frames/frame_ny_lights.webp',

      // === 3 ПРЕМИУМ-РАМКИ «ЭСТЕТИКА БАЛАНСА 2027» ===
      if (_storage.hasPremiumBalanceSet) ...[
        'assets/images/frames/frame_prem_silk.webp',
        'assets/images/frames/frame_prem_suede.webp',
        'assets/images/frames/frame_prem_cashmere.webp',
      ],
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.creamBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            MediaQuery.of(ctx).padding.bottom + 18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Оформление снимка',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkEspresso,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      Navigator.of(ctx).pop();
                      setState(() {
                        _userPhotos.removeWhere((p) => p.id == photo.id);
                      });
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: _burgundyAccent,
                      size: 18,
                    ),
                    label: const Text(
                      'Удалить фото',
                      style: TextStyle(
                        fontSize: 13,
                        color: _burgundyAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: PhotoColorPreset.values.map((preset) {
                  final selected = photo.filter == preset;
                  return ChoiceChip(
                    label: Text(
                      preset.title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w400,
                        color: AppTheme.darkEspresso,
                      ),
                    ),
                    selected: selected,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    selectedColor: AppTheme.matteGold.withValues(alpha: 0.28),
                    backgroundColor: Colors.white.withValues(alpha: 0.85),
                    onSelected: (_) {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      setSheetState(() => photo.filter = preset);
                      setState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.photo_size_select_small_rounded,
                    size: 18,
                    color: AppTheme.deepGold,
                  ),
                  Expanded(
                    child: Slider(
                      value: photo.scale.clamp(0.65, 1.85),
                      min: 0.65,
                      max: 1.85,
                      activeColor: AppTheme.matteGold,
                      inactiveColor: AppTheme.champagne,
                      onChanged: (val) {
                        setSheetState(() => photo.scale = val);
                        setState(() {});
                      },
                    ),
                  ),
                  const Icon(
                    Icons.photo_size_select_large_rounded,
                    size: 20,
                    color: AppTheme.deepGold,
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(
                    Icons.rotate_left_rounded,
                    size: 18,
                    color: AppTheme.deepGold,
                  ),
                  Expanded(
                    child: Slider(
                      value: photo.rotation.clamp(-0.65, 0.65),
                      min: -0.65,
                      max: 0.65,
                      activeColor: AppTheme.matteGold,
                      inactiveColor: AppTheme.champagne,
                      onChanged: (val) {
                        setSheetState(() => photo.rotation = val);
                        setState(() {});
                      },
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      setSheetState(() => photo.rotation = 0.0);
                      setState(() {});
                    },
                    child: const Text(
                      '0°',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepGold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 82,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(ctx).copyWith(
                    dragDevices: {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.mouse,
                      PointerDeviceKind.trackpad,
                    },
                  ),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: frames.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, idx) {
                      // 0-й элемент: формат «Без рамки» (доступен в пакетах на 9 и 12 фото)
                      if (idx == 0) {
                        final bool canUseFrameless =
                            _storage.maxPhotoSlots >= 9;
                        final bool isCurrent = photo.frameAsset.isEmpty;

                        return GestureDetector(
                          onTap: () {
                            if (!canUseFrameless) {
                              AudioService().playSfx('sfx/sfx_tap.mp3');
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: AppTheme.darkEspresso,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    action: SnackBarAction(
                                      label: 'В Магазин',
                                      textColor: AppTheme.matteGold,
                                      onPressed: () => context.push('/shop'),
                                    ),
                                    content: const Text(
                                      'Формат «Без рамки» откроется в пакетах на 9 и 12 фото ✨',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                );
                              return;
                            }

                            AudioService().playSfx('sfx/sfx_paper_stick.mp3');
                            setSheetState(() => photo.frameAsset = '');
                            setState(() {});
                          },
                          child: Container(
                            width: 62,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: canUseFrameless
                                  ? Colors.white.withValues(alpha: 0.7)
                                  : Colors.grey.shade300
                                      .withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isCurrent
                                    ? AppTheme.matteGold
                                    : AppTheme.champagne,
                                width: isCurrent ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  canUseFrameless
                                      ? Icons.crop_free_rounded
                                      : Icons.lock_outline_rounded,
                                  size: 22,
                                  color: canUseFrameless
                                      ? AppTheme.deepGold
                                      : Colors.grey.shade700,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Без\nрамки',
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 1.1,
                                    fontWeight: FontWeight.w600,
                                    color: canUseFrameless
                                        ? AppTheme.darkEspresso
                                        : Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      // Остальные элементы: классические, новогодние и премиум-рамки
                      final fPath = frames[idx - 1];
                      final isCurrent = photo.frameAsset == fPath;
                      return GestureDetector(
                        onTap: () {
                          AudioService().playSfx('sfx/sfx_paper_stick.mp3');
                          setSheetState(() => photo.frameAsset = fPath);
                          setState(() {});
                        },
                        child: Container(
                          width: 62,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isCurrent
                                  ? AppTheme.matteGold
                                  : AppTheme.champagne,
                              width: isCurrent ? 2 : 1,
                            ),
                          ),
                          child: SafeAssetImage(fPath, fit: BoxFit.contain),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _stickerGestureBaseScale = 1.0;
  double _stickerGestureBaseRotation = 0.0;

  /// Окно настройки размера, угла поворота и удаления стикера
  void _openStickerCustomizer(BoardStickerItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.creamBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            MediaQuery.of(ctx).padding.bottom + 18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Оформление стикера',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkEspresso,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      Navigator.of(ctx).pop();
                      setState(() {
                        _stickers.removeWhere((s) => s.id == item.id);
                      });
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: _burgundyAccent,
                      size: 18,
                    ),
                    label: const Text(
                      'Убрать с доски',
                      style: TextStyle(
                        fontSize: 13,
                        color: _burgundyAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.photo_size_select_small_rounded,
                    size: 18,
                    color: AppTheme.deepGold,
                  ),
                  Expanded(
                    child: Slider(
                      value: item.scale.clamp(0.6, 1.85),
                      min: 0.6,
                      max: 1.85,
                      activeColor: AppTheme.matteGold,
                      inactiveColor: AppTheme.champagne,
                      onChanged: (val) {
                        setSheetState(() => item.scale = val);
                        setState(() {});
                      },
                    ),
                  ),
                  const Icon(
                    Icons.photo_size_select_large_rounded,
                    size: 20,
                    color: AppTheme.deepGold,
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(
                    Icons.rotate_left_rounded,
                    size: 18,
                    color: AppTheme.deepGold,
                  ),
                  Expanded(
                    child: Slider(
                      value: item.rotation.clamp(-0.78, 0.78),
                      min: -0.78,
                      max: 0.78,
                      activeColor: AppTheme.matteGold,
                      inactiveColor: AppTheme.champagne,
                      onChanged: (val) {
                        setSheetState(() => item.rotation = val);
                        setState(() {});
                      },
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      setSheetState(() => item.rotation = 0.0);
                      setState(() {});
                    },
                    child: const Text(
                      '0°',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepGold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Альбом желаний: 5 стартовых открыты сразу, остальные базовые открываются за Звёздную пыль из Мастерской
  void _openWishAlbumSheet() {
    if (_isDeleteMode) {
      setState(() => _isDeleteMode = false);
    }
    AudioService().playSfx('sfx/sfx_tap.mp3');

    final bool hasPremium = _storage.hasPremiumBalanceSet;
    final bool isNy = SeasonManager().isNewYearActive();
    final bool hasNyPass = _storage.getBool('ny_season_pass_owned');

    bool isCrafted(String assetPath) =>
        _storage.getBool('unlocked_sticker_$assetPath');

    final List<_WishAlbumEntry> albumItems = [
      // === 5 СТАРТОВЫХ СТИКЕРОВ (открыты с самого начала) ===
      const _WishAlbumEntry(
        title: 'Загранпаспорт',
        assetPath: 'assets/images/stickers/trv_passport.webp',
        isUnlocked: true,
      ),
      const _WishAlbumEntry(
        title: 'Свежие пионы',
        assetPath: 'assets/images/stickers/hom_peonies.webp',
        isUnlocked: true,
      ),
      const _WishAlbumEntry(
        title: 'Золотая карта',
        assetPath: 'assets/images/stickers/fin_card.webp',
        isUnlocked: true,
      ),
      const _WishAlbumEntry(
        title: 'Аромасвеча',
        assetPath: 'assets/images/stickers/hom_candle.webp',
        isUnlocked: true,
      ),
      const _WishAlbumEntry(
        title: 'Аромат любви',
        assetPath: 'assets/images/stickers/lov_perfume.webp',
        isUnlocked: true,
      ),

      // === 30 БАЗОВЫХ СТИКЕРОВ (открываются за Звёздную пыль ✨ из Мастерской) ===
      // Финансы и успех
      _WishAlbumEntry(
        title: 'Ежедневник целей',
        assetPath: 'assets/images/stickers/fin_planner.webp',
        isUnlocked: isCrafted('assets/images/stickers/fin_planner.webp'),
        stardustCost: 40,
      ),
      _WishAlbumEntry(
        title: 'Макбук и кофе',
        assetPath: 'assets/images/stickers/fin_laptop.webp',
        isUnlocked: isCrafted('assets/images/stickers/fin_laptop.webp'),
        stardustCost: 60,
      ),
      _WishAlbumEntry(
        title: 'Сумка мечты',
        assetPath: 'assets/images/stickers/fin_bag.webp',
        isUnlocked: isCrafted('assets/images/stickers/fin_bag.webp'),
        stardustCost: 80,
      ),
      _WishAlbumEntry(
        title: 'Поток изобилия',
        assetPath: 'assets/images/stickers/fin_cash_ribbon.webp',
        isUnlocked: isCrafted('assets/images/stickers/fin_cash_ribbon.webp'),
        stardustCost: 100,
      ),
      _WishAlbumEntry(
        title: 'Часы успеха',
        assetPath: 'assets/images/stickers/fin_watch.webp',
        isUnlocked: isCrafted('assets/images/stickers/fin_watch.webp'),
        stardustCost: 120,
      ),
      _WishAlbumEntry(
        title: 'Бриллиант',
        assetPath: 'assets/images/stickers/fin_diamond.webp',
        isUnlocked: isCrafted('assets/images/stickers/fin_diamond.webp'),
        stardustCost: 150,
      ),

      // Путешествия
      _WishAlbumEntry(
        title: 'Камера воспоминаний',
        assetPath: 'assets/images/stickers/trv_camera.webp',
        isUnlocked: isCrafted('assets/images/stickers/trv_camera.webp'),
        stardustCost: 40,
      ),
      _WishAlbumEntry(
        title: 'Чемодан мечты',
        assetPath: 'assets/images/stickers/trv_suitcase.webp',
        isUnlocked: isCrafted('assets/images/stickers/trv_suitcase.webp'),
        stardustCost: 60,
      ),
      _WishAlbumEntry(
        title: 'Закат у океана',
        assetPath: 'assets/images/stickers/trv_sea_glass.webp',
        isUnlocked: isCrafted('assets/images/stickers/trv_sea_glass.webp'),
        stardustCost: 80,
      ),
      _WishAlbumEntry(
        title: 'Билет мечты',
        assetPath: 'assets/images/stickers/trv_plane.webp',
        isUnlocked: isCrafted('assets/images/stickers/trv_plane.webp'),
        stardustCost: 100,
      ),
      _WishAlbumEntry(
        title: 'Бунгало на воде',
        assetPath: 'assets/images/stickers/trv_bungalow.webp',
        isUnlocked: isCrafted('assets/images/stickers/trv_bungalow.webp'),
        stardustCost: 130,
      ),
      _WishAlbumEntry(
        title: 'Вилла у моря',
        assetPath: 'assets/images/stickers/trv_villa.webp',
        isUnlocked: isCrafted('assets/images/stickers/trv_villa.webp'),
        stardustCost: 150,
      ),

      // Дом и уют
      _WishAlbumEntry(
        title: 'Утренний ритуал',
        assetPath: 'assets/images/stickers/hom_tea_set.webp',
        isUnlocked: isCrafted('assets/images/stickers/hom_tea_set.webp'),
        stardustCost: 40,
      ),
      _WishAlbumEntry(
        title: 'Дизайнерский торшер',
        assetPath: 'assets/images/stickers/hom_lamp.webp',
        isUnlocked: isCrafted('assets/images/stickers/hom_lamp.webp'),
        stardustCost: 60,
      ),
      _WishAlbumEntry(
        title: 'Кресло букле',
        assetPath: 'assets/images/stickers/hom_armchair.webp',
        isUnlocked: isCrafted('assets/images/stickers/hom_armchair.webp'),
        stardustCost: 90,
      ),
      _WishAlbumEntry(
        title: 'Ключи от дома',
        assetPath: 'assets/images/stickers/hom_keys.webp',
        isUnlocked: isCrafted('assets/images/stickers/hom_keys.webp'),
        stardustCost: 120,
      ),
      _WishAlbumEntry(
        title: 'Автомобиль мечты',
        assetPath: 'assets/images/stickers/hom_car.webp',
        isUnlocked: isCrafted('assets/images/stickers/hom_car.webp'),
        stardustCost: 150,
      ),

      // Любовь и романтика
      _WishAlbumEntry(
        title: 'Любовное письмо',
        assetPath: 'assets/images/stickers/lov_letter.webp',
        isUnlocked: isCrafted('assets/images/stickers/lov_letter.webp'),
        stardustCost: 40,
      ),
      _WishAlbumEntry(
        title: 'Пикник на закате',
        assetPath: 'assets/images/stickers/lov_picnic.webp',
        isUnlocked: isCrafted('assets/images/stickers/lov_picnic.webp'),
        stardustCost: 60,
      ),
      _WishAlbumEntry(
        title: 'Ужин при свечах',
        assetPath: 'assets/images/stickers/lov_dinner.webp',
        isUnlocked: isCrafted('assets/images/stickers/lov_dinner.webp'),
        stardustCost: 80,
      ),
      _WishAlbumEntry(
        title: 'Вечернее платье',
        assetPath: 'assets/images/stickers/lov_dress.webp',
        isUnlocked: isCrafted('assets/images/stickers/lov_dress.webp'),
        stardustCost: 100,
      ),
      _WishAlbumEntry(
        title: 'Гармония пары',
        assetPath: 'assets/images/stickers/lov_swan.webp',
        isUnlocked: isCrafted('assets/images/stickers/lov_swan.webp'),
        stardustCost: 120,
      ),
      _WishAlbumEntry(
        title: 'Помолвка и союз',
        assetPath: 'assets/images/stickers/lov_rings.webp',
        isUnlocked: isCrafted('assets/images/stickers/lov_rings.webp'),
        stardustCost: 150,
      ),

      // Красота и гармония
      _WishAlbumEntry(
        title: 'Ягодный смузи',
        assetPath: 'assets/images/stickers/slf_smoothie.webp',
        isUnlocked: isCrafted('assets/images/stickers/slf_smoothie.webp'),
        stardustCost: 40,
      ),
      _WishAlbumEntry(
        title: 'Йога и баланс',
        assetPath: 'assets/images/stickers/slf_yoga.webp',
        isUnlocked: isCrafted('assets/images/stickers/slf_yoga.webp'),
        stardustCost: 60,
      ),
      _WishAlbumEntry(
        title: 'Вдохновение и книги',
        assetPath: 'assets/images/stickers/slf_books.webp',
        isUnlocked: isCrafted('assets/images/stickers/slf_books.webp'),
        stardustCost: 70,
      ),
      _WishAlbumEntry(
        title: 'Уход за собой',
        assetPath: 'assets/images/stickers/slf_skincare.webp',
        isUnlocked: isCrafted('assets/images/stickers/slf_skincare.webp'),
        stardustCost: 80,
      ),
      _WishAlbumEntry(
        title: 'Творчество и арт',
        assetPath: 'assets/images/stickers/slf_paint.webp',
        isUnlocked: isCrafted('assets/images/stickers/slf_paint.webp'),
        stardustCost: 90,
      ),
      _WishAlbumEntry(
        title: 'Туфли мечты',
        assetPath: 'assets/images/stickers/slf_heels.webp',
        isUnlocked: isCrafted('assets/images/stickers/slf_heels.webp'),
        stardustCost: 110,
      ),
      _WishAlbumEntry(
        title: 'Жемчужное колье',
        assetPath: 'assets/images/stickers/slf_jewelry.webp',
        isUnlocked: isCrafted('assets/images/stickers/slf_jewelry.webp'),
        stardustCost: 130,
      ),

      // === СЕЗОННЫЕ НОВОГОДНИЕ СТИКЕРЫ ===
      _WishAlbumEntry(
        title: 'Бокалы 2027',
        assetPath: 'assets/images/stickers/ny_champagne.webp',
        isUnlocked: isNy || hasNyPass,
        lockHint: 'Доступно в новогодний сезон или по пропуску 🎄',
      ),
      _WishAlbumEntry(
        title: 'Рождественский венок',
        assetPath: 'assets/images/stickers/ny_wreath.webp',
        isUnlocked: hasNyPass,
        lockHint: 'Откроется в Новогоднем пропуске в Магазине 🎄',
      ),
      _WishAlbumEntry(
        title: 'Письмо Санты',
        assetPath: 'assets/images/stickers/santa_envelope.webp',
        isUnlocked: hasNyPass,
        lockHint: 'Откроется в Новогоднем пропуске в Магазине 🎄',
      ),

      // === ПРЕМИУМ-КОЛЛЕКЦИЯ «ЭСТЕТИКА БАЛАНСА 2027» ===
      _WishAlbumEntry(
        title: 'Уютный вечер',
        assetPath: 'assets/images/stickers/prem_cozy_home.webp',
        isUnlocked: hasPremium,
        lockHint: 'Откроется в коллекции «Эстетика Баланса 2027» в Магазине ✨',
      ),
      _WishAlbumEntry(
        title: 'Шопинг мечты',
        assetPath: 'assets/images/stickers/prem_shopping_bags.webp',
        isUnlocked: hasPremium,
        lockHint: 'Откроется в коллекции «Эстетика Баланса 2027» в Магазине ✨',
      ),
      _WishAlbumEntry(
        title: 'СПА-уикенд',
        assetPath: 'assets/images/stickers/prem_spa_weekend.webp',
        isUnlocked: hasPremium,
        lockHint: 'Откроется в коллекции «Эстетика Баланса 2027» в Магазине ✨',
      ),
      _WishAlbumEntry(
        title: 'Финансовая подушка',
        assetPath: 'assets/images/stickers/prem_savings_jar.webp',
        isUnlocked: hasPremium,
        lockHint: 'Откроется в коллекции «Эстетика Баланса 2027» в Магазине ✨',
      ),
      _WishAlbumEntry(
        title: 'Матча и пилатес',
        assetPath: 'assets/images/stickers/prem_pilates_matcha.webp',
        isUnlocked: hasPremium,
        lockHint: 'Откроется в коллекции «Эстетика Баланса 2027» в Магазине ✨',
      ),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.creamBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.78,
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.of(ctx).padding.bottom + 14,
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
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Альбом желаний ✨',
                      style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                            fontSize: 21,
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.matteGold.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_storage.stardust} ✨',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepGold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Собирай заказы в Мастерской, чтобы открывать новые стикеры за Звёздную пыль',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.82,
                ),
                itemCount: albumItems.length,
                itemBuilder: (_, idx) {
                  final entry = albumItems[idx];

                  if (!entry.isUnlocked) {
                    final bool isStardustUnlockable = entry.stardustCost > 0;
                    final bool canAfford =
                        _storage.stardust >= entry.stardustCost;

                    return GestureDetector(
                      onTap: () async {
                        AudioService().playSfx('sfx/sfx_tap.mp3');

                        // 1. Базовый стикер, открываемый за Звёздную пыль из Мастерской
                        if (isStardustUnlockable) {
                          if (canAfford) {
                            await _storage.spendStardust(entry.stardustCost);
                            await _storage.setBool(
                              'unlocked_sticker_${entry.assetPath}',
                              true,
                            );
                            await AudioService().playSfx('sfx/sfx_merge.mp3');
                            AudioService().triggerMediumHaptic();

                            if (!mounted) return;
                            setState(() {
                              _stickers.add(
                                BoardStickerItem(
                                  id: 'st_${DateTime.now().millisecondsSinceEpoch}',
                                  assetPath: entry.assetPath,
                                  relX: 0.30 + ((_stickers.length % 4) * 0.06),
                                  relY: 0.35 + ((_stickers.length % 3) * 0.06),
                                  rotation:
                                      (_stickers.length.isEven) ? -0.05 : 0.05,
                                ),
                              );
                            });
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: AppTheme.deepGold,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  content: Text(
                                    'Стикер «${entry.title}» открыт и добавлен на доску! ✨',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              );
                          } else {
                            // Не хватает пыли — предлагаем перейти в Мастерскую
                            Navigator.of(ctx).pop();
                            showDialog(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                backgroundColor: AppTheme.creamBackground,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  side: const BorderSide(
                                    color: AppTheme.matteGold,
                                  ),
                                ),
                                title: Text(
                                  'Нужно ${entry.stardustCost} ✨',
                                  style: Theme.of(dCtx)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontSize: 19),
                                ),
                                content: Text(
                                  'У тебя сейчас ${_storage.stardust} ✨. Загляни в Мастерскую слияния, выполни пару заказов и открой стикер «${entry.title}»!',
                                  style: Theme.of(dCtx)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(fontSize: 14),
                                ),
                                actionsPadding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                actions: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextButton(
                                          onPressed: () {
                                            AudioService().playSfx(
                                              'sfx/sfx_tap.mp3',
                                            );
                                            Navigator.of(dCtx).pop();
                                          },
                                          child: const Text(
                                            'Позже',
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.deepGold,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 2,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 12,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                          ),
                                          onPressed: () {
                                            AudioService().playSfx(
                                              'sfx/sfx_tap.mp3',
                                            );
                                            Navigator.of(dCtx).pop();
                                            context.go('/merge');
                                          },
                                          child: const FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              'В Мастерскую',
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }
                          return;
                        }

                        // 2. Премиум или сезонный стикер из Магазина
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppTheme.darkEspresso,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              action: SnackBarAction(
                                label: 'В Магазин',
                                textColor: AppTheme.matteGold,
                                onPressed: () => context.push('/shop'),
                              ),
                              content: Text(
                                entry.lockHint,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: canAfford && isStardustUnlockable
                                ? AppTheme.matteGold
                                : Colors.grey.shade400,
                            width: canAfford && isStardustUnlockable ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Opacity(
                                    opacity: 0.35,
                                    child: SafeAssetImage(
                                      entry.assetPath,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      color: isStardustUnlockable
                                          ? (canAfford
                                              ? AppTheme.deepGold
                                              : Colors.black
                                                  .withValues(alpha: 0.55))
                                          : Colors.black
                                              .withValues(alpha: 0.55),
                                    ),
                                    child: isStardustUnlockable
                                        ? Text(
                                            '${entry.stardustCost} ✨',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.lock_outline_rounded,
                                            size: 15,
                                            color: Colors.white,
                                          ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entry.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // Открытый стикер (можно добавлять на доску повторно)
                  return GestureDetector(
                    onTap: () {
                      AudioService().playSfx('sfx/sfx_paper_stick.mp3');
                      AudioService().triggerMediumHaptic();
                      setState(() {
                        _stickers.add(
                          BoardStickerItem(
                            id: 'st_${DateTime.now().millisecondsSinceEpoch}',
                            assetPath: entry.assetPath,
                            relX: 0.30 + ((_stickers.length % 4) * 0.06),
                            relY: 0.35 + ((_stickers.length % 3) * 0.06),
                            rotation: (_stickers.length.isEven) ? -0.05 : 0.05,
                          ),
                        );
                      });
                      Navigator.of(ctx).pop();
                    },
                    child: AppTheme.buildGlassCard(
                      padding: const EdgeInsets.all(8),
                      borderRadius: 16,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: SafeAssetImage(
                              entry.assetPath,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.darkEspresso,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Выбор фона доски желаний (все 10 фонов: базовые, новогодние и премиум)
  void _openBoardBackgroundsSheet() {
    if (_isDeleteMode) {
      setState(() => _isDeleteMode = false);
    }
    AudioService().playSfx('sfx/sfx_tap.mp3');

    final bool hasPremium = _storage.hasPremiumBalanceSet;
    final bool isNy = SeasonManager().isNewYearActive();
    final bool hasNyPass = _storage.getBool('ny_season_pass_owned');

    final backgrounds = [
      // === БАЗОВЫЕ ФОНЫ (открыты всегда) ===
      (
        title: 'Тёплый лён и шампань',
        path: 'assets/images/boards/board_base_linen.webp',
        isUnlocked: true,
        lockHint: '',
      ),
      (
        title: 'Натуральная пробка',
        path: 'assets/images/boards/board_base_cork.webp',
        isUnlocked: true,
        lockHint: '',
      ),
      (
        title: 'Светлый мрамор',
        path: 'assets/images/boards/board_base_marble.webp',
        isUnlocked: true,
        lockHint: '',
      ),
      (
        title: 'Мягкий велюр',
        path: 'assets/images/boards/board_base_velvet.webp',
        isUnlocked: true,
        lockHint: '',
      ),

      // === НОВОГОДНИЕ СЕЗОННЫЕ ФОНЫ ===
      (
        title: 'Изумрудный бархат',
        path: 'assets/images/boards/board_ny_emerald.webp',
        isUnlocked: isNy || hasNyPass,
        lockHint: 'Доступно в новогодний сезон или по пропуску 🎄',
      ),
      (
        title: 'Брызги шампанского',
        path: 'assets/images/boards/board_ny_champagne.webp',
        isUnlocked: isNy || hasNyPass,
        lockHint: 'Доступно в новогодний сезон или по пропуску 🎄',
      ),
      (
        title: 'Зимнее шале',
        path: 'assets/images/boards/board_ny_chalet.webp',
        isUnlocked: hasNyPass,
        lockHint: 'Откроется в Новогоднем пропуске в Магазине 🎄',
      ),

      // === ПРЕМИУМ-ФОНЫ «ЭСТЕТИКА БАЛАНСА 2027» ===
      (
        title: 'Кремовый шёлк 2027',
        path: 'assets/images/boards/board_prem_silk.webp',
        isUnlocked: hasPremium,
        lockHint: 'Откроется в коллекции «Эстетика Баланса 2027» ✨',
      ),
      (
        title: 'Тёплый кашемир',
        path: 'assets/images/boards/board_prem_cashmere.webp',
        isUnlocked: hasPremium,
        lockHint: 'Откроется в коллекции «Эстетика Баланса 2027» ✨',
      ),
      (
        title: 'Звёздная ночь 2027',
        path: 'assets/images/boards/board_prem_starry.webp',
        isUnlocked: hasPremium,
        lockHint: 'Откроется в коллекции «Эстетика Баланса 2027» ✨',
      ),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.creamBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Container(
        height: (MediaQuery.of(ctx).size.height * 0.76).clamp(440.0, 640.0),
        padding: EdgeInsets.fromLTRB(
          18,
          14,
          18,
          MediaQuery.of(ctx).padding.bottom + 16,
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
            const SizedBox(height: 12),
            Text(
              'Фоны доски ✨',
              style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                    fontSize: 21,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Выбери настроение для своей карты желаний',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: GridView.builder(
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                ),
                itemCount: backgrounds.length,
                itemBuilder: (_, idx) {
                  final bg = backgrounds[idx];
                  final isSelected = _selectedBoardBg == bg.path;

                  return GestureDetector(
                    onTap: () async {
                      if (!bg.isUnlocked) {
                        AudioService().playSfx('sfx/sfx_tap.mp3');
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppTheme.darkEspresso,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              action: SnackBarAction(
                                label: 'В Магазин',
                                textColor: AppTheme.matteGold,
                                onPressed: () => context.push('/shop'),
                              ),
                              content: Text(
                                bg.lockHint,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          );
                        return;
                      }

                      AudioService().playSfx('sfx/sfx_paper_stick.mp3');
                      await _storage.setString('selected_board_bg', bg.path);
                      setState(() => _selectedBoardBg = bg.path);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.matteGold
                              : AppTheme.champagne,
                          width: isSelected ? 2.4 : 1.2,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Opacity(
                              opacity: bg.isUnlocked ? 1.0 : 0.45,
                              child: SafeAssetImage(bg.path, fit: BoxFit.cover),
                            ),
                            if (!bg.isUnlocked)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withValues(alpha: 0.5),
                                  ),
                                  child: const Icon(
                                    Icons.lock_outline_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            Positioned(
                              left: 8,
                              right: 8,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.creamBackground
                                      .withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        bg.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.darkEspresso,
                                        ),
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        size: 14,
                                        color: AppTheme.deepGold,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Выбор из 3 готовых эстетичных шаблонов раскладки стикеров и фото
  void _openLayoutTemplatesSheet() {
    if (_isDeleteMode) {
      setState(() => _isDeleteMode = false);
    }
    AudioService().playSfx('sfx/sfx_tap.mp3');

    final templates = [
      (
        title: 'Гармония баланса ✨',
        subtitle: 'Классическая композиция по всей доске',
        stickerCoords: const [
          (0.12, 0.27, -0.06),
          (0.62, 0.28, 0.05),
          (0.37, 0.43, -0.02),
          (0.14, 0.59, 0.04),
          (0.60, 0.58, -0.04),
        ],
        photoCoords: const [
          (0.38, 0.35, -0.04),
          (0.12, 0.45, 0.04),
          (0.56, 0.48, -0.03),
        ],
      ),
      (
        title: 'Магия круга 🌙',
        subtitle: 'Симметричный венок вокруг центрального желания',
        stickerCoords: const [
          (0.12, 0.30, -0.08),
          (0.64, 0.30, 0.08),
          (0.38, 0.26, 0.0),
          (0.18, 0.58, 0.05),
          (0.56, 0.58, -0.05),
        ],
        photoCoords: const [
          (0.35, 0.42, 0.0),
          (0.12, 0.48, -0.05),
          (0.58, 0.48, 0.05),
        ],
      ),
      (
        title: 'Фокус 2027 🥂',
        subtitle: 'Акцентный коллаж в стиле модного журнала',
        stickerCoords: const [
          (0.60, 0.26, 0.06),
          (0.14, 0.34, -0.05),
          (0.58, 0.46, -0.04),
          (0.16, 0.58, 0.03),
          (0.54, 0.62, 0.04),
        ],
        photoCoords: const [
          (0.24, 0.36, -0.03),
          (0.44, 0.46, 0.04),
          (0.20, 0.56, -0.02),
        ],
      ),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.creamBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          18,
          14,
          18,
          MediaQuery.of(ctx).padding.bottom + 18,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.champagne,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Шаблоны раскладки ✨',
              style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                    fontSize: 21,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Выбери готовую композицию — или двигай элементы вручную',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            ...templates.map((tpl) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () {
                    AudioService().playSfx('sfx/sfx_paper_stick.mp3');
                    AudioService().triggerMediumHaptic();
                    setState(() {
                      for (int i = 0; i < _stickers.length; i++) {
                        final c =
                            tpl.stickerCoords[i % tpl.stickerCoords.length];
                        _stickers[i].relX = c.$1;
                        _stickers[i].relY = c.$2;
                        _stickers[i].rotation = c.$3;
                      }
                      for (int i = 0; i < _userPhotos.length; i++) {
                        final p = tpl.photoCoords[i % tpl.photoCoords.length];
                        _userPhotos[i].relX = p.$1;
                        _userPhotos[i].relY = p.$2;
                        _userPhotos[i].rotation = p.$3;
                      }
                    });
                    Navigator.of(ctx).pop();
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: AppTheme.buildGlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    borderRadius: 18,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.matteGold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_mosaic_outlined,
                            color: AppTheme.deepGold,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tpl.title,
                                style:
                                    Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tpl.subtitle,
                                style: Theme.of(ctx)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.deepGold,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _syncBoardSessionState();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets platformInsets =
        PlatformService.instance.getPlatformInsets();
    final zodiac = ZodiacCalculator.fromKey(
      _storage.getString('user_zodiac_key'),
    );
    final santaPhase = SeasonManager().getSecretSantaPhase();
    final double effectiveBottom =
        SafeZoneCalculator.getEffectiveSafeInsets(context).bottom;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double boardW = constraints.maxWidth;
          final double boardH = constraints.maxHeight;

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Полноэкранный фон доски желаний
              SafeAssetImage(_selectedBoardBg, fit: BoxFit.cover),

              // 2. Интерактивный слой личных фотографий в рамках Polaroid (нижний слой)
              ..._userPhotos.map((photo) {
                return Positioned(
                  left: photo.relX * boardW,
                  top: photo.relY * boardH,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PolaroidPhotoWidget(
                        localImagePath: photo.localPath,
                        webImageBytes: photo.webBytes,
                        frameAssetPath: photo.frameAsset,
                        filterPreset: photo.filter,
                        rotationAngle: photo.rotation,
                        scaleFactor: photo.scale,
                        onScaleChanged: (newScale) {
                          if (_isDeleteMode) return;
                          setState(() => photo.scale = newScale);
                        },
                        onRotationChanged: (newAngle) {
                          if (_isDeleteMode) return;
                          setState(() => photo.rotation = newAngle);
                        },
                        onTap: () {
                          if (_isDeleteMode) {
                            AudioService().playSfx('sfx/sfx_tap.mp3');
                            setState(() {
                              _userPhotos.removeWhere((p) => p.id == photo.id);
                            });
                          } else {
                            _openPhotoCustomizer(photo);
                          }
                        },
                        onDragUpdate: (delta) {
                          if (_isDeleteMode) return;
                          setState(() {
                            photo.relX =
                                ((photo.relX * boardW + delta.dx) / boardW)
                                    .clamp(0.05, 0.68);
                            photo.relY =
                                ((photo.relY * boardH + delta.dy) / boardH)
                                    .clamp(0.16, 0.74);
                          });
                        },
                      ),
                      if (_isDeleteMode)
                        Positioned(
                          top: -6,
                          right: -6,
                          child: GestureDetector(
                            onTap: () {
                              AudioService().playSfx('sfx/sfx_tap.mp3');
                              setState(() {
                                _userPhotos
                                    .removeWhere((p) => p.id == photo.id);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: _burgundyAccent,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),

              // 3. Интерактивный слой стикеров (всегда поверх фотографий)
              ..._stickers.map((item) {
                final double stickerSize = 84.0 * item.scale.clamp(0.6, 1.85);
                return Positioned(
                  left: item.relX * boardW,
                  top: item.relY * boardH,
                  child: GestureDetector(
                    onTap: () {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      if (_isDeleteMode) {
                        setState(() {
                          _stickers.removeWhere((s) => s.id == item.id);
                        });
                      } else {
                        _openStickerCustomizer(item);
                      }
                    },
                    onScaleStart: _isDeleteMode
                        ? null
                        : (_) {
                            _stickerGestureBaseScale = item.scale;
                            _stickerGestureBaseRotation = item.rotation;
                          },
                    onScaleUpdate: _isDeleteMode
                        ? null
                        : (details) {
                            setState(() {
                              if (details.pointerCount >= 2) {
                                item.scale =
                                    (_stickerGestureBaseScale * details.scale)
                                        .clamp(0.6, 1.85);
                                item.rotation = (_stickerGestureBaseRotation +
                                        details.rotation)
                                    .clamp(-0.78, 0.78);
                              } else {
                                item.relX = ((item.relX * boardW +
                                            details.focalPointDelta.dx) /
                                        boardW)
                                    .clamp(0.05, 0.72);
                                item.relY = ((item.relY * boardH +
                                            details.focalPointDelta.dy) /
                                        boardH)
                                    .clamp(0.16, 0.76);
                              }
                            });
                          },
                    onScaleEnd: _isDeleteMode
                        ? null
                        : (_) =>
                            AudioService().playSfx('sfx/sfx_paper_stick.mp3'),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Transform.rotate(
                          angle: item.rotation,
                          child: SafeAssetImage(
                            item.assetPath,
                            width: stickerSize,
                            height: stickerSize,
                            fit: BoxFit.contain,
                          ),
                        ),
                        if (_isDeleteMode)
                          Positioned(
                            top: -6,
                            right: -6,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: _burgundyAccent,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),

              // 4. ВЕРХНИЙ HUD И ПАНЕЛЬ БЫСТРОГО ДОСТУПА
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(
                    top: platformInsets.top + 8,
                    left: 14,
                    right: 14,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppTheme.buildGlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        borderRadius: 20,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: () {
                                AudioService().playSfx('sfx/sfx_tap.mp3');
                                context.go('/');
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppTheme.matteGold
                                      .withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.home_rounded,
                                  size: 20,
                                  color: AppTheme.deepGold,
                                ),
                              ),
                            ),
                            _HudCounter(
                              svgPath: 'assets/ui/hud/ic_energy.svg',
                              value: '${_storage.energy}/100',
                            ),
                            _HudCounter(
                              svgPath: 'assets/ui/hud/ic_star.svg',
                              value: '${_storage.stardust}',
                            ),
                            _HudCounter(
                              svgPath: 'assets/ui/hud/ic_crystal.svg',
                              value: '${_storage.crystals}',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Быстрые кнопки под HUD + «Альбом желаний»
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              _BoardQuickIcon(
                                svgPath: 'assets/ui/settings/ic_envelope.svg',
                                tooltip: 'Карта дня',
                                onTap: () =>
                                    AppRouter.openDailyRitual(initialTab: 0),
                              ),
                              const SizedBox(width: 6),
                              _BoardQuickIcon(
                                svgPath: zodiac?.iconPath ??
                                    'assets/ui/zodiac/ic_zodiac_medallion.svg',
                                tooltip: 'Голос Звезд',
                                onTap: () =>
                                    AppRouter.openDailyRitual(initialTab: 1),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: _openWishAlbumSheet,
                                child: AppTheme.buildGlassCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  borderRadius: 14,
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_outlined,
                                        size: 18,
                                        color: AppTheme.deepGold,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Альбом желаний',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.darkEspresso,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              _BoardQuickIcon(
                                svgPath:
                                    'assets/ui/settings/ic_pair_forecast.svg',
                                tooltip: 'Карта совпадения 2027',
                                onTap: () {
                                  AudioService().playSfx('sfx/sfx_tap.mp3');
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (_) => const PairForecastSheet(),
                                  );
                                },
                              ),
                              if (santaPhase == SecretSantaPhase.active) ...[
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () {
                                    AudioService().playSfx('sfx/sfx_tap.mp3');
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (_) => const SantaSendSheet(),
                                    );
                                  },
                                  child: AppTheme.buildGlassCard(
                                    padding: const EdgeInsets.all(6),
                                    borderRadius: 14,
                                    child: const SafeAssetImage(
                                      'assets/images/stickers/santa_envelope.webp',
                                      width: 28,
                                      height: 28,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),

                      if (_isDeleteMode) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _burgundyAccent.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Нажми на стикер или фото, чтобы убрать с доски',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 5. ПЛАВАЮЩИЕ КНОПКИ ДЕЙСТВИЙ (Корзина + Фоны + Шаблоны + Фото + Камера)
              Positioned(
                right: 14,
                bottom:
                    SafeZoneCalculator.getEffectiveSafeInsets(context).bottom +
                        78,
                child: Column(
                  children: [
                    // Корзина
                    GestureDetector(
                      onTap: () {
                        AudioService().playSfx('sfx/sfx_tap.mp3');
                        setState(() => _isDeleteMode = !_isDeleteMode);
                      },
                      child: AppTheme.buildGlassCard(
                        tintColor: _isDeleteMode
                            ? _burgundyAccent
                            : AppTheme.creamBackground,
                        padding: const EdgeInsets.all(10),
                        borderRadius: 18,
                        child: Icon(
                          _isDeleteMode
                              ? Icons.check_rounded
                              : Icons.delete_outline_rounded,
                          color: _isDeleteMode ? Colors.white : _burgundyAccent,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Фоны доски
                    GestureDetector(
                      onTap: _openBoardBackgroundsSheet,
                      child: AppTheme.buildGlassCard(
                        padding: const EdgeInsets.all(10),
                        borderRadius: 18,
                        child: const Icon(
                          Icons.wallpaper_outlined,
                          color: AppTheme.deepGold,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Шаблоны раскладки
                    GestureDetector(
                      onTap: _openLayoutTemplatesSheet,
                      child: AppTheme.buildGlassCard(
                        padding: const EdgeInsets.all(10),
                        borderRadius: 18,
                        child: const Icon(
                          Icons.auto_awesome_mosaic_outlined,
                          color: AppTheme.deepGold,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Добавление фото (с ограничением maxPhotoSlots)
                    GestureDetector(
                      onTap: _onAddPersonalPhoto,
                      child: AppTheme.buildGlassCard(
                        padding: const EdgeInsets.all(10),
                        borderRadius: 18,
                        child: Column(
                          children: [
                            const Icon(
                              Icons.add_photo_alternate_outlined,
                              color: AppTheme.deepGold,
                              size: 22,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_userPhotos.length}/${_storage.maxPhotoSlots}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.darkEspresso,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Студия экспорта
                    GestureDetector(
                      onTap: () {
                        AudioService().playSfx('sfx/sfx_polaroid.mp3');
                        final snapshot = BoardSnapshotData(
                          boardBackgroundAsset: _selectedBoardBg,
                          boardWidth: boardW,
                          boardHeight: boardH,
                          photos: _userPhotos
                              .map(
                                (p) => ExportedPhotoData(
                                  localPath: p.localPath,
                                  webBytes: p.webBytes,
                                  frameAsset: p.frameAsset,
                                  filter: p.filter,
                                  relX: p.relX,
                                  relY: p.relY,
                                  rotation: p.rotation,
                                  scale: p.scale,
                                ),
                              )
                              .toList(),
                          stickers: _stickers
                              .map(
                                (s) => ExportedStickerData(
                                  assetPath: s.assetPath,
                                  relX: s.relX,
                                  relY: s.relY,
                                  rotation: s.rotation,
                                  scale: s.scale,
                                ),
                              )
                              .toList(),
                        );
                        context.push('/export', extra: snapshot);
                      },
                      child: AppTheme.buildGlassCard(
                        padding: const EdgeInsets.all(10),
                        borderRadius: 18,
                        child: SvgPicture.asset(
                          'assets/ui/settings/ic_camera.svg',
                          width: 22,
                          height: 28,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 6. НИЖНЯЯ НАВИГАЦИЯ (Доска / Мастерская / Покупки)
              Positioned(
                left: 14,
                right: 14,
                bottom:
                    SafeZoneCalculator.getEffectiveSafeInsets(context).bottom +
                        12,
                child: AppTheme.buildGlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  borderRadius: 22,
                  child: Row(
                    children: [
                      Expanded(
                        child: _BottomNavItem(
                          svgPath: 'assets/ui/nav/ic_nav_board.svg',
                          label: 'Доска',
                          isActive: true,
                          onTap: () {},
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _BottomNavItem(
                          svgPath: 'assets/ui/nav/ic_nav_merge.svg',
                          label: 'Мастерская',
                          isActive: false,
                          onTap: () {
                            AudioService().playSfx('sfx/sfx_tap.mp3');
                            context.go('/merge');
                          },
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _BottomNavItem(
                          svgPath: 'assets/ui/nav/ic_nav_shop.svg',
                          label: 'Покупки',
                          isActive: false,
                          onTap: () {
                            AudioService().playSfx('sfx/sfx_tap.mp3');
                            context.push('/shop');
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HudCounter extends StatelessWidget {
  final String svgPath;
  final String value;

  const _HudCounter({required this.svgPath, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(svgPath, width: 18, height: 24),
        const SizedBox(width: 6),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
        ),
      ],
    );
  }
}

class _BoardQuickIcon extends StatelessWidget {
  final String svgPath;
  final String tooltip;
  final VoidCallback onTap;

  const _BoardQuickIcon({
    required this.svgPath,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AudioService().playSfx('sfx/sfx_tap.mp3');
        onTap();
      },
      child: AppTheme.buildGlassCard(
        padding: const EdgeInsets.all(8),
        borderRadius: 14,
        child: SvgPicture.asset(svgPath, width: 22, height: 28),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final String svgPath;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.svgPath,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.matteGold.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(svgPath, width: 18, height: 24),
            const SizedBox(width: 5),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        fontWeight:
                            isActive ? FontWeight.w600 : FontWeight.w500,
                        color: isActive
                            ? AppTheme.deepGold
                            : AppTheme.darkEspresso,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
