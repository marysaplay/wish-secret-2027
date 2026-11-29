import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../services/audio_service.dart';
import '../../../core/widgets/safe_asset_image.dart';

enum PhotoColorPreset {
  natural('Оригинал'),
  warmGold('Теплое золото'),
  vintage('Винтаж Pinterest'),
  winterFrost('Зимний иней');

  final String title;
  const PhotoColorPreset(this.title);

  /// Матрицы клиентской цветокоррекции (работают мгновенно на GPU без сервера)
  ColorFilter? get colorFilter {
    switch (this) {
      case PhotoColorPreset.natural:
        return null;
      case PhotoColorPreset.warmGold:
        return const ColorFilter.matrix([
          1.08,
          0.04,
          0.00,
          0,
          8,
          0.02,
          1.03,
          0.00,
          0,
          4,
          0.00,
          0.00,
          0.90,
          0,
          0,
          0.00,
          0.00,
          0.00,
          1,
          0,
        ]);
      case PhotoColorPreset.vintage:
        return const ColorFilter.matrix([
          0.95,
          0.12,
          0.05,
          0,
          10,
          0.05,
          0.92,
          0.08,
          0,
          8,
          0.02,
          0.10,
          0.85,
          0,
          12,
          0.00,
          0.00,
          0.00,
          1,
          0,
        ]);
      case PhotoColorPreset.winterFrost:
        return const ColorFilter.matrix([
          0.96,
          0.02,
          0.06,
          0,
          6,
          0.02,
          1.00,
          0.08,
          0,
          8,
          0.04,
          0.06,
          1.12,
          0,
          12,
          0.00,
          0.00,
          0.00,
          1,
          0,
        ]);
    }
  }
}

class PolaroidPhotoWidget extends StatefulWidget {
  final String? localImagePath;
  final Uint8List? webImageBytes;
  final String frameAssetPath;
  final PhotoColorPreset filterPreset;
  final double rotationAngle;
  final double scaleFactor;
  final VoidCallback? onTap;
  final ValueChanged<Offset>? onDragUpdate;
  final ValueChanged<double>? onScaleChanged;
  final ValueChanged<double>? onRotationChanged;

  const PolaroidPhotoWidget({
    super.key,
    this.localImagePath,
    this.webImageBytes,
    required this.frameAssetPath,
    this.filterPreset = PhotoColorPreset.warmGold,
    this.rotationAngle = -0.04,
    this.scaleFactor = 1.0,
    this.onTap,
    this.onDragUpdate,
    this.onScaleChanged,
    this.onRotationChanged,
  });

  @override
  State<PolaroidPhotoWidget> createState() => _PolaroidPhotoWidgetState();
}

class _PolaroidPhotoWidgetState extends State<PolaroidPhotoWidget> {
  double _baseScale = 1.0;
  double _baseRotation = 0.0;

  Widget _buildRawPhoto() {
    if (widget.webImageBytes != null && widget.webImageBytes!.isNotEmpty) {
      return Image.memory(
        widget.webImageBytes!,
        fit: BoxFit.cover,
        cacheWidth: 600,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _buildEmptyPlaceholder(),
      );
    }
    if (widget.localImagePath != null && widget.localImagePath!.isNotEmpty) {
      return Image.network(
        widget.localImagePath!,
        fit: BoxFit.cover,
        cacheWidth: 600,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _buildEmptyPlaceholder(),
      );
    }
    return _buildEmptyPlaceholder();
  }

  Widget _buildEmptyPlaceholder() {
    return Container(
      color: const Color(0xFFEDE4D8),
      child: const Icon(Icons.photo_camera_outlined, color: Color(0xFFB89225)),
    );
  }

  /// Аккуратная стилизованная заглушка рамки (рисуется ТОЛЬКО если .webp файл не найден)
  Widget _buildFallbackFrame() {
    Color frameBg = const Color(0xFFFAF6F0);
    Color borderColor = const Color(0xFFD8C5A3);
    double borderWidth = 1.5;
    IconData? cornerBadge;
    Color badgeColor = const Color(0xFFC8A252);

    if (widget.frameAssetPath.contains('tape')) {
      frameBg = const Color(0xFFFDFBF7);
      borderColor = const Color(0xFFE5D7C1);
      cornerBadge = Icons.bookmark_rounded;
    } else if (widget.frameAssetPath.contains('gold')) {
      frameBg = const Color(0xFFF9F3E6);
      borderColor = const Color(0xFFC8A252);
      borderWidth = 2.6;
    } else if (widget.frameAssetPath.contains('floral')) {
      frameBg = const Color(0xFFF6F5EE);
      borderColor = const Color(0xFF8FA68E);
      cornerBadge = Icons.eco_rounded;
      badgeColor = const Color(0xFF5D7A5C);
    } else if (widget.frameAssetPath.contains('frost')) {
      frameBg = const Color(0xFFF2F7FA);
      borderColor = const Color(0xFFA7C7DC);
      cornerBadge = Icons.ac_unit_rounded;
      badgeColor = const Color(0xFF6B9EC2);
    } else if (widget.frameAssetPath.contains('pine')) {
      frameBg = const Color(0xFFF2F5F0);
      borderColor = const Color(0xFF2D5A43);
      cornerBadge = Icons.park_rounded;
      badgeColor = const Color(0xFF1B4D3E);
    } else if (widget.frameAssetPath.contains('wax')) {
      frameBg = const Color(0xFFF7EFE4);
      borderColor = const Color(0xFF8E3542);
      cornerBadge = Icons.verified_rounded;
      badgeColor = const Color(0xFF7B2430);
    } else if (widget.frameAssetPath.contains('silk')) {
      frameBg = const Color(0xFFFFFDF9);
      borderColor = const Color(0xFFD9BC7A);
      borderWidth = 2.2;
      cornerBadge = Icons.auto_awesome_rounded;
    } else if (widget.frameAssetPath.contains('suede')) {
      frameBg = const Color(0xFFE8D8C4);
      borderColor = const Color(0xFFA67C52);
      borderWidth = 2.0;
    } else if (widget.frameAssetPath.contains('cashmere')) {
      frameBg = const Color(0xFFF3EAE0);
      borderColor = const Color(0xFFCBB8A2);
      borderWidth = 2.0;
    }

    return Container(
      decoration: BoxDecoration(
        color: frameBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (cornerBadge != null)
            Positioned(
              right: 8,
              bottom: 6,
              child: Icon(cornerBadge, size: 15, color: badgeColor),
            ),
        ],
      ),
    );
  }

  /// Отступы фото строго под внутреннее прозрачное окно выбранной рамки
  EdgeInsets _windowPadding(double w, double h) {
    if (widget.frameAssetPath.isEmpty) {
      return EdgeInsets.zero;
    }
    if (widget.frameAssetPath.contains('tape')) {
      return EdgeInsets.fromLTRB(w * 0.05, h * 0.11, w * 0.05, h * 0.045);
    }
    if (widget.frameAssetPath.contains('polaroid')) {
      return EdgeInsets.fromLTRB(w * 0.055, h * 0.045, w * 0.055, h * 0.135);
    }
    return EdgeInsets.fromLTRB(w * 0.045, h * 0.04, w * 0.045, h * 0.04);
  }

  @override
  Widget build(BuildContext context) {
    final filter = widget.filterPreset.colorFilter;
    final photoWithFilter = filter != null
        ? ColorFiltered(colorFilter: filter, child: _buildRawPhoto())
        : _buildRawPhoto();

    final double safeScale = widget.scaleFactor.clamp(0.65, 1.85);
    final double cardW = 128.0 * safeScale;
    final double cardH = 168.0 * safeScale;
    final bool isFrameless = widget.frameAssetPath.isEmpty;

    return GestureDetector(
      onTap: () {
        AudioService().playSfx('sfx/sfx_tap.mp3');
        widget.onTap?.call();
      },
      onScaleStart: (_) {
        _baseScale = widget.scaleFactor;
        _baseRotation = widget.rotationAngle;
      },
      onScaleUpdate: (details) {
        if (details.pointerCount >= 2) {
          if (widget.onScaleChanged != null) {
            final nextScale = (_baseScale * details.scale).clamp(0.65, 1.85);
            widget.onScaleChanged!(nextScale);
          }
          if (widget.onRotationChanged != null) {
            final nextAngle =
                (_baseRotation + details.rotation).clamp(-0.75, 0.75);
            widget.onRotationChanged!(nextAngle);
          }
        } else {
          widget.onDragUpdate?.call(details.focalPointDelta);
        }
      },
      onScaleEnd: (_) {
        AudioService().playSfx('sfx/sfx_paper_stick.mp3');
      },
      child: Transform.rotate(
        angle: widget.rotationAngle,
        child: SizedBox(
          width: cardW,
          height: cardH,
          child: isFrameless
              ? Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: photoWithFilter,
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    // 1. Внутренняя фотография строго по контуру окна рамки
                    Padding(
                      padding: _windowPadding(cardW, cardH),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: photoWithFilter,
                      ),
                    ),

                                        // 2. Рамка .webp поверх снимка (заглушка рисуется только при отсутствии файла)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Image.asset(
                          widget.frameAssetPath,
                          fit: BoxFit.fill,
                          cacheWidth: 500,
                          errorBuilder: (_, __, ___) => _buildFallbackFrame(),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
