import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/season/season_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/safe_asset_image.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';
import '../logic/board_exporter.dart';
import '../../vision_board/models/board_snapshot_data.dart';
import '../../vision_board/widgets/polaroid_photo_widget.dart';

enum ExportAspectFormat {
  story9x16(9 / 16, 'Сторис и обои (9:16)'),
  post1x1(1.0, 'Пост на страницу (1:1)');

  final double ratio;
  final String label;
  const ExportAspectFormat(this.ratio, this.label);
}

class ExportPreviewScreen extends StatefulWidget {
  final BoardSnapshotData? snapshot;

  const ExportPreviewScreen({
    super.key,
    this.snapshot,
  });

  @override
  State<ExportPreviewScreen> createState() => _ExportPreviewScreenState();
}

class _ExportPreviewScreenState extends State<ExportPreviewScreen> {
  final GlobalKey _exportCanvasKey = GlobalKey();
  final StorageService _storage = StorageService();

  ExportAspectFormat _selectedFormat = ExportAspectFormat.story9x16;
  bool _hideWatermark = false;
  bool _isProcessing = false;

  static const List<String> _headerPresets = [
    'Моя карта желаний 2027 ✨',
    'В потоке изобилия и любви',
    'Мои главные мечты на 2027 год',
    'Без надписи',
  ];
  int _selectedHeaderIndex = 0;

  bool get _canRemoveWatermark =>
      _storage.isWatermarkRemoved || _storage.hasPremiumBalanceSet;

  @override
  void initState() {
    super.initState();
    _hideWatermark = _canRemoveWatermark;
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.darkEspresso,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            message,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white,
              height: 1.35,
            ),
          ),
        ),
      );
  }

  Future<void> _handleStoryShare() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final ok = await BoardExporter.exportToStories(_exportCanvasKey);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    if (ok) {
      _showToast('Карта готова для Сторис! Спасибо, что делишься магией ✨');
    }
  }

  Future<void> _handleWallShare() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final ok = await BoardExporter.exportToWallPost(_exportCanvasKey);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    if (ok) {
      _showToast('Открытка для публикации на странице подготовлена 💫');
    }
  }

  Future<void> _handleSaveGallery() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final ok = await BoardExporter.saveToDeviceGallery(_exportCanvasKey);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    _showToast(
      ok
          ? (kIsWeb
              ? 'Карта желаний скачана в папку «Загрузки»! ✨'
              : 'Обои сохранены в галерею телефона! ✨')
          : 'Не удалось сохранить изображение. Проверь доступ к галерее.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isNy = SeasonManager().isNewYearActive();
    final String boardBg = isNy
        ? 'assets/images/boards/board_ny_emerald.webp'
        : 'assets/images/boards/board_base_linen.webp';
    final String currentHeader = _headerPresets[_selectedHeaderIndex];

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            children: [
              // Верхняя панель экрана студии
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      context.pop();
                    },
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: AppTheme.darkEspresso,
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Студия экспорта',
                        maxLines: 1,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontSize: 22.sp.clamp(20.0, 25.0)),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 8),

              // Переключатель формата: 9:16 (Сторис/Обои) или 1:1 (Пост на страницу)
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
                  children: ExportAspectFormat.values.map((format) {
                    final bool isSelected = _selectedFormat == format;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          AudioService().playSfx('sfx/sfx_tap.mp3');
                          setState(() => _selectedFormat = format);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            vertical: 9,
                            horizontal: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.matteGold
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              format.label,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white
                                        : AppTheme.darkEspresso,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),

              // ПРЕДПРОСМОТР ХОЛСТА ДЛЯ ЭКСПОРТА (RepaintBoundary)
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _selectedFormat.ratio,
                    child: RepaintBoundary(
                      key: _exportCanvasKey,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.matteGold,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(19),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Фон текущей доски игрока
                              SafeAssetImage(
                                widget.snapshot?.boardBackgroundAsset ??
                                    boardBg,
                                fit: BoxFit.cover,
                              ),

                              // Слой размещенных стикеров и фото игрока (точная раскладка 1 в 1 с доски)
                              if (widget.snapshot != null)
                                Builder(
                                  builder: (context) {
                                    final double srcW =
                                        widget.snapshot!.boardWidth > 0
                                            ? widget.snapshot!.boardWidth
                                            : 390.0;
                                    final double srcH =
                                        widget.snapshot!.boardHeight > 0
                                            ? widget.snapshot!.boardHeight
                                            : 844.0;

                                    return FittedBox(
                                      fit: BoxFit.contain,
                                      alignment: Alignment.center,
                                      child: SizedBox(
                                        width: srcW,
                                        height: srcH,
                                        child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            // 1. Личные фотографии в рамках
                                            ...widget.snapshot!.photos.map(
                                              (photo) {
                                                return Positioned(
                                                  left: photo.relX * srcW,
                                                  top: photo.relY * srcH,
                                                  child: IgnorePointer(
                                                    child: PolaroidPhotoWidget(
                                                      localImagePath:
                                                          photo.localPath,
                                                      webImageBytes:
                                                          photo.webBytes,
                                                      frameAssetPath:
                                                          photo.frameAsset,
                                                      filterPreset:
                                                          photo.filter,
                                                      rotationAngle:
                                                          photo.rotation,
                                                      scaleFactor: photo.scale,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),

                                            // 2. Стикеры поверх фотографий
                                            ...widget.snapshot!.stickers.map(
                                              (item) {
                                                final double stickerSize =
                                                    84.0 *
                                                        item.scale.clamp(
                                                          0.6,
                                                          1.85,
                                                        );
                                                return Positioned(
                                                  left: item.relX * srcW,
                                                  top: item.relY * srcH,
                                                  child: Transform.rotate(
                                                    angle: item.rotation,
                                                    child: SafeAssetImage(
                                                      item.assetPath,
                                                      width: stickerSize,
                                                      height: stickerSize,
                                                      fit: BoxFit.contain,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                )
                              else
                                _DemoBoardStickersPreview(),

                              // Эстетичный заголовок сверху
                              if (currentHeader != 'Без надписи')
                                Positioned(
                                  top: 16,
                                  left: 14,
                                  right: 14,
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.creamBackground
                                            .withValues(alpha: 0.9),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: AppTheme.matteGold
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          currentHeader,
                                          maxLines: 1,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(fontSize: 15),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              // Водяной знак «Секрет Желаний» внизу (если не отключен)
                              if (!_hideWatermark)
                                Positioned(
                                  bottom: 12,
                                  right: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.35,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const SafeAssetImage(
                                          'assets/images/branding/watermark_export.webp',
                                          width: 16,
                                          height: 16,
                                        ),
                                        const SizedBox(width: 6),
                                        const Text(
                                          'Секрет Желаний',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Выбор подписи на открытке (все 4 варианта видны без скролла мышью)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: List.generate(_headerPresets.length, (idx) {
                  final selected = idx == _selectedHeaderIndex;
                  return ChoiceChip(
                    label: Text(_headerPresets[idx]),
                    selected: selected,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    selectedColor: AppTheme.matteGold.withValues(alpha: 0.25),
                    backgroundColor: Colors.white.withValues(alpha: 0.85),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      color: AppTheme.darkEspresso,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                    onSelected: (_) {
                      AudioService().playSfx('sfx/sfx_tap.mp3');
                      setState(() => _selectedHeaderIndex = idx);
                    },
                  );
                }),
              ),
              const SizedBox(height: 8),

              // Переключатель скрытия водяного знака
              Row(
                children: [
                  if (!_canRemoveWatermark)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: SvgPicture.asset(
                        'assets/ui/settings/ic_lock.svg',
                        width: 16,
                        height: 20,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      'Скрыть логотип «Секрет Желаний»',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    value: _hideWatermark,
                    activeTrackColor: AppTheme.matteGold,
                    onChanged: (val) {
                      if (!_canRemoveWatermark) {
                        AudioService().playSfx('sfx/sfx_tap.mp3');
                        _showToast(
                          'Скрытие логотипа доступно в пакете «12 личных фото» или «Эстетика Баланса 2027» ✨',
                        );
                        return;
                      }
                      setState(() => _hideWatermark = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // НИЖНЯЯ ПАНЕЛЬ КНОПОК: В Сторис / На страницу / В галерею
              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : _handleStoryShare,
                        icon: SvgPicture.asset(
                          'assets/ui/settings/ic_share_story.svg',
                          width: 18,
                          height: 24,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'В Сторис ✨',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _isProcessing ? null : _handleWallShare,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          side: const BorderSide(color: AppTheme.matteGold),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: SvgPicture.asset(
                          'assets/ui/settings/ic_share_wall.svg',
                          width: 18,
                          height: 24,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'На страницу',
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _isProcessing ? null : _handleSaveGallery,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: const BorderSide(color: AppTheme.matteGold),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Icon(
                        Icons.download_rounded,
                        color: AppTheme.darkEspresso,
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
}

/// Вспомогательный слой отображения стикеров на предпросмотре
class _DemoBoardStickersPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Stack(
        children: [
          Align(
            alignment: Alignment(-0.6, -0.25),
            child: SafeAssetImage(
              'assets/images/stickers/trv_passport.webp',
              width: 72,
              height: 72,
            ),
          ),
          Align(
            alignment: Alignment(0.65, -0.1),
            child: SafeAssetImage(
              'assets/images/stickers/prem_cozy_home.webp',
              width: 78,
              height: 78,
            ),
          ),
          Align(
            alignment: Alignment(0.0, 0.45),
            child: SafeAssetImage(
              'assets/images/stickers/ny_champagne.webp',
              width: 72,
              height: 72,
            ),
          ),
        ],
      ),
    );
  }
}
