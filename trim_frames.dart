import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  final dir = Directory('assets/images/frames');
  if (!dir.existsSync()) {
    print('Папка assets/images/frames не найдена');
    return;
  }

  for (final file in dir.listSync().whereType<File>()) {
    if (!file.path.toLowerCase().endsWith('.webp')) continue;

    final bytes = file.readAsBytesSync();
    // Пробуем декодировать как PNG (если предыдущий скрипт перезаписал байты) или как WebP
    final raw = img.decodeImage(bytes);
    if (raw == null) {
      print('Не удалось прочитать: ${file.path}');
      continue;
    }

    // Приводим к RGBA (4 канала с прозрачностью)
    final rgba = raw.convert(numChannels: 4);

    // 1. Заливаем прозрачностью внешний белый фон (начиная с 4 углов картинки)
    _floodFillTransparent(rgba, 0, 0);
    _floodFillTransparent(rgba, rgba.width - 1, 0);
    _floodFillTransparent(rgba, 0, rgba.height - 1);
    _floodFillTransparent(rgba, rgba.width - 1, rgba.height - 1);

    // 2. Заливаем прозрачностью внутреннее белое/серое окно в центре рамки
    _floodFillTransparent(rgba, rgba.width ~/ 2, rgba.height ~/ 2);

    // 3. Обрезаем пустые прозрачные поля по контуру самой рамки
    final trimmed = img.trim(rgba, mode: img.TrimMode.transparent);

    file.writeAsBytesSync(img.encodePng(trimmed));
    print(
        'Прозрачность очищена: ${file.path} (${trimmed.width}x${trimmed.height})');
  }
}

/// Заменяет сплошной белый/светлый фон на прозрачный, не задевая саму рамку
void _floodFillTransparent(img.Image image, int startX, int startY) {
  final startPixel = image.getPixel(startX, startY);
  if (startPixel.a < 20) return;

  // Заливаем только светлые/белые пиксели фона (R, G, B > 225)
  if (startPixel.r < 225 || startPixel.g < 225 || startPixel.b < 225) return;

  final visited = List.generate(
    image.height,
    (_) => List.filled(image.width, false),
  );
  final queue = <(int, int)>[(startX, startY)];
  visited[startY][startX] = true;

  while (queue.isNotEmpty) {
    final (x, y) = queue.removeLast();
    image.setPixelRgba(x, y, 0, 0, 0, 0);

    for (final (nx, ny) in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
      if (nx < 0 || ny < 0 || nx >= image.width || ny >= image.height) continue;
      if (visited[ny][nx]) continue;
      visited[ny][nx] = true;

      final p = image.getPixel(nx, ny);
      if (p.a > 10 && p.r >= 220 && p.g >= 220 && p.b >= 220) {
        queue.add((nx, ny));
      }
    }
  }
}
