import 'dart:convert';
import 'dart:typed_data';

import '../widgets/polaroid_photo_widget.dart';

enum BoardItemType { sticker, personalPhoto }

enum BoardSector {
  finance('finance', 'Финансы и карьера'),
  travel('travel', 'Путешествия и мир'),
  home('home', 'Дом и уют'),
  love('love', 'Любовь и тело'),
  holiday('holiday', 'Новогодняя магия 2027');

  final String key;
  final String title;
  const BoardSector(this.key, this.title);
}

class BoardItemModel {
  final String id;
  final BoardItemType type;
  final BoardSector sector;

  /// Для стикера — путь к ассету (например, assets/images/stickers/trv_passport.webp)
  /// Для личного фото — локальный путь к файлу на устройстве
  final String assetOrFilePath;

  /// Для личного фото в Web-версии (VK Mini Apps / Яндекс Игры)
  final Uint8List? webImageBytes;

  /// Путь к рамке Polaroid (для personalPhoto)
  String frameAssetPath;

  /// Клиентский цветовой фильтр (для personalPhoto)
  PhotoColorPreset filterPreset;

  /// Относительные координаты на холсте (0.0 – 1.0) для независимости от размера экрана
  double relX;
  double relY;

  /// Масштаб элемента (по умолчанию 1.0) и угол наклона в радианах
  double scale;
  double rotation;

  /// Порядок наложения слоев (z-index)
  int zIndex;

  BoardItemModel({
    required this.id,
    required this.type,
    required this.sector,
    required this.assetOrFilePath,
    this.webImageBytes,
    this.frameAssetPath = 'assets/images/frames/frame_base_polaroid.webp',
    this.filterPreset = PhotoColorPreset.warmGold,
    required this.relX,
    required this.relY,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 1,
  });

  bool get isPersonalPhoto => type == BoardItemType.personalPhoto;
  bool get isSticker => type == BoardItemType.sticker;

  BoardItemModel copyWith({
    String? frameAssetPath,
    PhotoColorPreset? filterPreset,
    double? relX,
    double? relY,
    double? scale,
    double? rotation,
    int? zIndex,
  }) {
    return BoardItemModel(
      id: id,
      type: type,
      sector: sector,
      assetOrFilePath: assetOrFilePath,
      webImageBytes: webImageBytes,
      frameAssetPath: frameAssetPath ?? this.frameAssetPath,
      filterPreset: filterPreset ?? this.filterPreset,
      relX: relX ?? this.relX,
      relY: relY ?? this.relY,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'sector': sector.key,
      'assetOrFilePath': assetOrFilePath,
      'webImageBase64': webImageBytes != null
          ? base64Encode(webImageBytes!)
          : null,
      'frameAssetPath': frameAssetPath,
      'filterPreset': filterPreset.name,
      'relX': relX,
      'relY': relY,
      'scale': scale,
      'rotation': rotation,
      'zIndex': zIndex,
    };
  }

  factory BoardItemModel.fromJson(Map<String, dynamic> json) {
    final String? base64Str = json['webImageBase64'] as String?;

    return BoardItemModel(
      id: json['id'] as String,
      type: BoardItemType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => BoardItemType.sticker,
      ),
      sector: BoardSector.values.firstWhere(
        (s) => s.key == json['sector'],
        orElse: () => BoardSector.finance,
      ),
      assetOrFilePath: json['assetOrFilePath'] as String,
      webImageBytes: base64Str != null ? base64Decode(base64Str) : null,
      frameAssetPath:
          (json['frameAssetPath'] as String?) ??
          'assets/images/frames/frame_base_polaroid.webp',
      filterPreset: PhotoColorPreset.values.firstWhere(
        (p) => p.name == json['filterPreset'],
        orElse: () => PhotoColorPreset.warmGold,
      ),
      relX: (json['relX'] as num).toDouble(),
      relY: (json['relY'] as num).toDouble(),
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      zIndex: (json['zIndex'] as int?) ?? 1,
    );
  }
}
