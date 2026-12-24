import 'dart:io';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Platform abstraction for offline optical character recognition.
abstract class OcrEngine {
  /// Recognizes text from an image file at [path] and returns paragraphs/lines
  /// ordered top-to-bottom, left-to-right.
  Future<List<String>> recognizeImage(String path);

  /// Creates the offline OCR engine for the current platform.
  factory OcrEngine.create() {
    if (Platform.isAndroid || Platform.isIOS) {
      return MobileMlKitOcrEngine();
    }
    if (Platform.isMacOS) {
      return MacosOcrEngine();
    }
    throw UnsupportedError(
      'Offline OCR is supported only on Android, iOS, and macOS.',
    );
  }
}

/// Android and iOS implementation backed by bundled Google ML Kit Latin model.
class MobileMlKitOcrEngine implements OcrEngine {
  @override
  Future<List<String>> recognizeImage(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final RecognizedText result;
    try {
      result = await recognizer.processImage(InputImage.fromFilePath(path));
    } finally {
      await recognizer.close();
    }

    final sortedBlocks = [...result.blocks]..sort((a, b) {
      final topCompare = a.boundingBox.top.compareTo(b.boundingBox.top);
      if (topCompare != 0) return topCompare;
      return a.boundingBox.left.compareTo(b.boundingBox.left);
    });

    final paragraphs = <String>[];
    for (final block in sortedBlocks) {
      final sortedLines = [...block.lines]..sort((a, b) {
        final topCompare = a.boundingBox.top.compareTo(b.boundingBox.top);
        if (topCompare != 0) return topCompare;
        return a.boundingBox.left.compareTo(b.boundingBox.left);
      });
      final joined = sortedLines
          .map((line) => line.text.trim())
          .where((text) => text.isNotEmpty)
          .map((text) => text.replaceAll(RegExp(r'\s+'), ' ').trim())
          .toSet()
          .join(' ');
      if (joined.isNotEmpty) {
        paragraphs.add(joined);
      }
    }
    return paragraphs;
  }
}

/// macOS implementation backed by Apple Vision via MethodChannel.
class MacosOcrEngine implements OcrEngine {
  MacosOcrEngine([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('docuoffline/ocr');

  final MethodChannel _channel;

  @override
  Future<List<String>> recognizeImage(String path) async {
    final result = await _channel.invokeMethod<List<dynamic>>(
      'recognizeImage',
      <String, dynamic>{'path': path},
    );
    if (result == null) return const [];
    return result
        .whereType<String>()
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }
}
