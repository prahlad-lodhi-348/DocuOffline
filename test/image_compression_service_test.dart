import 'dart:io';

import 'package:docuoffline/features/converter/data/image_compression_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  late Directory directory;
  late ImageCompressionService service;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'docuoffline_image_compress_',
    );
    service = ImageCompressionService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('compresses JPEG with the selected quality preset', () async {
    final image = img.Image(width: 32, height: 32);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        image.setPixelRgb(x, y, x * 7, y * 7, (x + y) * 3);
      }
    }
    final file = File('${directory.path}/input.jpg');
    await file.writeAsBytes(img.encodeJpg(image, quality: 100));

    final compressed = await service.compressFile(
      file.path,
      ImageCompressionPreset.smallFile,
    );

    expect(img.decodeJpg(compressed), isNotNull);
  });

  test('compresses PNG without losing transparency', () async {
    final image = img.Image(width: 2, height: 2, numChannels: 4);
    image.setPixelRgba(0, 0, 255, 0, 0, 80);
    final file = File('${directory.path}/input.png');
    await file.writeAsBytes(img.encodePng(image));

    final compressed = await service.compressFile(
      file.path,
      ImageCompressionPreset.balanced,
    );
    final decoded = img.decodePng(compressed);

    expect(decoded, isNotNull);
    expect(decoded!.getPixel(0, 0).a.toInt(), 80);
  });

  test('rejects file types without a supported compressor', () async {
    final file = File('${directory.path}/input.webp');
    await file.writeAsBytes([1, 2, 3]);

    expect(
      service.compressFile(file.path, ImageCompressionPreset.balanced),
      throwsA(isA<UnsupportedError>()),
    );
  });
}
