import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() async {
  const int width = 600;
  const int height = 800;

  final bytes = _createGoldCardPng(width, height);
  final file = File('assets/images/branding/scratch_card_cover.webp');
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes);

  stdout.writeln('Готово! Файл создан: ${file.path}');
}

Uint8List _createGoldCardPng(int width, int height) {
  final raw = BytesBuilder();
  final rng = Random(2027);

  for (int y = 0; y < height; y++) {
    raw.addByte(0);
    final double ty = y / height;
    for (int x = 0; x < width; x++) {
      final double tx = x / width;
      final double wave = sin(tx * pi * 3 + ty * pi * 2) * 0.06;
      final double t = (tx * 0.45 + ty * 0.55 + wave).clamp(0.0, 1.0);

      int r = (243 * (1 - t) + 196 * t).round();
      int g = (229 * (1 - t) + 158 * t).round();
      int b = (171 * (1 - t) + 46 * t).round();

      final int grain = rng.nextInt(7) - 3;
      r = (r + grain).clamp(0, 255);
      g = (g + grain).clamp(0, 255);
      b = (b + grain).clamp(0, 255);

      raw.addByte(r);
      raw.addByte(g);
      raw.addByte(b);
      raw.addByte(255);
    }
  }

  final compressed = zlib.encode(raw.toBytes());
  final png = BytesBuilder();
  png.add([137, 80, 78, 71, 13, 10, 26, 10]); // Валидная сигнатура PNG

  void addChunk(String type, List<int> data) {
    final len = ByteData(4)..setUint32(0, data.length);
    png.add(len.buffer.asUint8List());
    final typeBytes = type.codeUnits;
    png.add(typeBytes);
    png.add(data);
    final crc = _crc32([...typeBytes, ...data]);
    final crcBytes = ByteData(4)..setUint32(0, crc);
    png.add(crcBytes.buffer.asUint8List());
  }

  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, 6);
  addChunk('IHDR', ihdr.buffer.asUint8List());
  addChunk('IDAT', compressed);
  addChunk('IEND', []);

  return png.toBytes();
}

int _crc32(List<int> data) {
  int crc = 0xFFFFFFFF;
  for (final byte in data) {
    crc ^= byte;
    for (int i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >>> 1) ^ 0xEDB88320 : (crc >>> 1);
    }
  }
  return crc ^ 0xFFFFFFFF;
}
