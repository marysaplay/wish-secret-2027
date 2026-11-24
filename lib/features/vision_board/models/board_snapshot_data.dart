import 'dart:typed_data';
import '../widgets/polaroid_photo_widget.dart';

class ExportedPhotoData {
  final String? localPath;
  final Uint8List? webBytes;
  final String frameAsset;
  final PhotoColorPreset filter;
  final double relX;
  final double relY;
  final double rotation;
  final double scale;

  const ExportedPhotoData({
    this.localPath,
    this.webBytes,
    required this.frameAsset,
    required this.filter,
    required this.relX,
    required this.relY,
    required this.rotation,
    required this.scale,
  });
}

class ExportedStickerData {
  final String assetPath;
  final double relX;
  final double relY;
  final double rotation;
  final double scale;

  const ExportedStickerData({
    required this.assetPath,
    required this.relX,
    required this.relY,
    required this.rotation,
    required this.scale,
  });
}

class BoardSnapshotData {
  final String boardBackgroundAsset;
  final List<ExportedPhotoData> photos;
  final List<ExportedStickerData> stickers;
  final double boardWidth;
  final double boardHeight;

  const BoardSnapshotData({
    required this.boardBackgroundAsset,
    required this.photos,
    required this.stickers,
    this.boardWidth = 390.0,
    this.boardHeight = 844.0,
  });
}
