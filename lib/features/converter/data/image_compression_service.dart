import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

enum ImageCompressionPreset {
  smallFile(jpegQuality: 45, pngLevel: 9),
  balanced(jpegQuality: 70, pngLevel: 6),
  highQuality(jpegQuality: 90, pngLevel: 1);

  const ImageCompressionPreset({
    required this.jpegQuality,
    required this.pngLevel,
  });

  final int jpegQuality;
  final int pngLevel;
}

class ImageSizeAdjustResult {
  const ImageSizeAdjustResult({
    required this.bytes,
    required this.extension,
    required this.mimeType,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String extension;
  final String mimeType;
  final int width;
  final int height;
}

class ImageCompressionService {
  static const int maxUpscaleDimension = 4096;

  Future<Uint8List> compressFile(
    String path,
    ImageCompressionPreset preset,
  ) async {
    final extension = path.split('.').last.toLowerCase();
    if (extension != 'jpg' && extension != 'jpeg' && extension != 'png') {
      throw UnsupportedError('Only JPG and PNG compression is supported.');
    }
    final bytes = await File(path).readAsBytes();
    return compute(_compressImage, (
      bytes: bytes,
      extension: extension,
      preset: preset,
    ));
  }

  /// Reduces an image to fit at or below [targetBytes] using quality binary
  /// search and proportional downscaling when needed.
  Future<ImageSizeAdjustResult> reduceToTargetSize(
    String path, {
    required int targetBytes,
  }) async {
    if (targetBytes <= 0) {
      throw ArgumentError.value(targetBytes, 'targetBytes', 'Must be positive.');
    }
    final extension = path.split('.').last.toLowerCase();
    if (extension != 'jpg' && extension != 'jpeg' && extension != 'png') {
      throw UnsupportedError('Only JPG and PNG resizing is supported.');
    }
    final bytes = await File(path).readAsBytes();
    return compute(_reduceToTargetWorker, (
      bytes: bytes,
      extension: extension,
      targetBytes: targetBytes,
    ));
  }

  /// Increases image dimensions by [scaleFactor] and/or encodes at high quality
  /// to reach at least [minTargetBytes] (within [maxUpscaleDimension]).
  Future<ImageSizeAdjustResult> increaseImageSize(
    String path, {
    double scaleFactor = 2.0,
    int? minTargetBytes,
  }) async {
    final extension = path.split('.').last.toLowerCase();
    if (extension != 'jpg' && extension != 'jpeg' && extension != 'png') {
      throw UnsupportedError('Only JPG and PNG resizing is supported.');
    }
    final bytes = await File(path).readAsBytes();
    return compute(_increaseImageWorker, (
      bytes: bytes,
      extension: extension,
      scaleFactor: scaleFactor.clamp(1.0, 4.0),
      minTargetBytes: minTargetBytes,
    ));
  }
}

typedef _CompressionInput =
    ({Uint8List bytes, String extension, ImageCompressionPreset preset});

Uint8List _compressImage(_CompressionInput input) {
  final decoded = img.decodeImage(input.bytes);
  if (decoded == null) {
    throw const FormatException('The selected image could not be decoded.');
  }
  final oriented = img.bakeOrientation(decoded);
  return switch (input.extension) {
    'jpg' ||
    'jpeg' => img.encodeJpg(oriented, quality: input.preset.jpegQuality),
    'png' => img.encodePng(oriented, level: input.preset.pngLevel),
    _ => throw UnsupportedError('Unsupported image format.'),
  };
}

typedef _TargetReduceInput =
    ({Uint8List bytes, String extension, int targetBytes});

ImageSizeAdjustResult _reduceToTargetWorker(_TargetReduceInput input) {
  final decoded = img.decodeImage(input.bytes);
  if (decoded == null) {
    throw const FormatException('The selected image could not be decoded.');
  }
  final base = img.bakeOrientation(decoded);

  // If input is PNG and already fits under targetBytes, keep lossless PNG.
  if (input.extension == 'png') {
    final maxPng = Uint8List.fromList(img.encodePng(base, level: 9));
    if (maxPng.length <= input.targetBytes) {
      return ImageSizeAdjustResult(
        bytes: maxPng,
        extension: 'png',
        mimeType: 'image/png',
        width: base.width,
        height: base.height,
      );
    }
  }

  // Binary search JPEG quality across progressive scale steps.
  const scales = [1.0, 0.85, 0.7, 0.55, 0.4, 0.25, 0.15];
  ImageSizeAdjustResult? smallestCandidate;

  for (final scale in scales) {
    final targetW = math.max(16, (base.width * scale).round());
    final targetH = math.max(16, (base.height * scale).round());
    final candidate =
        scale == 1.0
            ? base
            : img.copyResize(
              base,
              width: targetW,
              height: targetH,
              interpolation: img.Interpolation.average,
            );

    var low = 15;
    var high = 95;
    Uint8List? bestUnder;
    while (low <= high) {
      final mid = (low + high) ~/ 2;
      final encoded = Uint8List.fromList(img.encodeJpg(candidate, quality: mid));
      if (smallestCandidate == null ||
          encoded.length < smallestCandidate.bytes.length) {
        smallestCandidate = ImageSizeAdjustResult(
          bytes: encoded,
          extension: 'jpg',
          mimeType: 'image/jpeg',
          width: candidate.width,
          height: candidate.height,
        );
      }
      if (encoded.length <= input.targetBytes) {
        bestUnder = encoded;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }

    if (bestUnder != null) {
      return ImageSizeAdjustResult(
        bytes: bestUnder,
        extension: 'jpg',
        mimeType: 'image/jpeg',
        width: candidate.width,
        height: candidate.height,
      );
    }
  }

  return smallestCandidate!;
}

typedef _IncreaseInput =
    ({
      Uint8List bytes,
      String extension,
      double scaleFactor,
      int? minTargetBytes,
    });

ImageSizeAdjustResult _increaseImageWorker(_IncreaseInput input) {
  final decoded = img.decodeImage(input.bytes);
  if (decoded == null) {
    throw const FormatException('The selected image could not be decoded.');
  }
  final base = img.bakeOrientation(decoded);
  final maxCurrentDim = math.max(base.width, base.height);
  final maxAllowedScale =
      maxCurrentDim > 0
          ? ImageCompressionService.maxUpscaleDimension / maxCurrentDim
          : 1.0;

  ImageSizeAdjustResult encodeAtScale(double requestedScale, {bool forcePng = false}) {
    final safeScale = math.max(1.0, math.min(requestedScale, math.max(1.0, maxAllowedScale)));
    final targetW = math.max(1, (base.width * safeScale).round());
    final targetH = math.max(1, (base.height * safeScale).round());
    final resized =
        safeScale <= 1.01
            ? base
            : img.copyResize(
              base,
              width: targetW,
              height: targetH,
              interpolation: img.Interpolation.cubic,
            );
    final usePng = forcePng || input.extension == 'png';
    final encoded =
        usePng
            ? Uint8List.fromList(img.encodePng(resized, level: 1))
            : Uint8List.fromList(img.encodeJpg(resized, quality: 100));
    return ImageSizeAdjustResult(
      bytes: encoded,
      extension: usePng ? 'png' : 'jpg',
      mimeType: usePng ? 'image/png' : 'image/jpeg',
      width: resized.width,
      height: resized.height,
    );
  }

  var result = encodeAtScale(input.scaleFactor);
  final minBytes = input.minTargetBytes;
  if (minBytes == null || result.bytes.length >= minBytes) {
    return result;
  }

  // Step up scale toward maxUpscaleDimension if minimum target bytes not met yet.
  for (final stepScale in [2.0, 2.5, 3.0, 3.5, 4.0]) {
    if (stepScale <= input.scaleFactor) continue;
    final candidate = encodeAtScale(stepScale);
    if (candidate.bytes.length > result.bytes.length) {
      result = candidate;
    }
    if (result.bytes.length >= minBytes) {
      return result;
    }
  }

  // If still smaller (e.g. flat solid JPEG), lossless PNG preserves valid image at larger size.
  if (result.bytes.length < minBytes && input.extension != 'png') {
    final pngCandidate = encodeAtScale(
      math.max(input.scaleFactor, 2.0),
      forcePng: true,
    );
    if (pngCandidate.bytes.length > result.bytes.length) {
      result = pngCandidate;
    }
  }

  return result;
}
