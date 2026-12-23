import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart' as pdf_reader;

import '../../converter/converter_service.dart' show ConversionCancelled;

enum PdfCompressionPreset {
  smallFile(maxDimension: 1200, scale: 1.5, jpegQuality: 45),
  balanced(maxDimension: 1650, scale: 2.0, jpegQuality: 68),
  highQuality(maxDimension: 2200, scale: 2.6, jpegQuality: 85);

  const PdfCompressionPreset({
    required this.maxDimension,
    required this.scale,
    required this.jpegQuality,
  });

  final double maxDimension;
  final double scale;
  final int jpegQuality;
}

class PdfCompressionResult {
  const PdfCompressionResult({
    required this.bytes,
    required this.fileName,
    required this.originalSizeBytes,
    required this.compressedSizeBytes,
    required this.pageCount,
  });

  final Uint8List bytes;
  final String fileName;
  final int originalSizeBytes;
  final int compressedSizeBytes;
  final int pageCount;
}

/// Compresses or increases PDF size offline by rendering pages at controlled
/// resolution and JPEG quality, one page at a time to keep memory usage low.
class PdfCompressionService {
  Future<PdfCompressionResult> compressPdf({
    required String pdfPath,
    required String displayName,
    required PdfCompressionPreset preset,
    required void Function(String status) onStatus,
    required bool Function() isCancelled,
  }) {
    return _rebuildPdf(
      pdfPath: pdfPath,
      displayName: displayName,
      maxDimension: preset.maxDimension,
      scale: preset.scale,
      jpegQuality: preset.jpegQuality,
      suffix: 'compressed',
      onStatus: onStatus,
      isCancelled: isCancelled,
    );
  }

  /// Reduces PDF size to at or below [targetBytes] by stepping through
  /// progressively smaller resolution/quality profiles.
  Future<PdfCompressionResult> reducePdfToTargetSize({
    required String pdfPath,
    required String displayName,
    required int targetBytes,
    required void Function(String status) onStatus,
    required bool Function() isCancelled,
  }) async {
    const profiles = [
      (maxDim: 1650.0, scale: 2.0, quality: 68),
      (maxDim: 1200.0, scale: 1.5, quality: 45),
      (maxDim: 950.0, scale: 1.2, quality: 32),
      (maxDim: 750.0, scale: 0.95, quality: 22),
    ];

    PdfCompressionResult? smallest;
    for (final profile in profiles) {
      if (isCancelled()) throw const ConversionCancelled();
      final candidate = await _rebuildPdf(
        pdfPath: pdfPath,
        displayName: displayName,
        maxDimension: profile.maxDim,
        scale: profile.scale,
        jpegQuality: profile.quality,
        suffix: 'compressed',
        onStatus: onStatus,
        isCancelled: isCancelled,
      );
      if (smallest == null ||
          candidate.compressedSizeBytes < smallest.compressedSizeBytes) {
        smallest = candidate;
      }
      if (candidate.compressedSizeBytes <= targetBytes) {
        return candidate;
      }
    }
    return smallest!;
  }

  /// Increases PDF resolution and quality (and optionally targets at least
  /// [minTargetBytes]).
  Future<PdfCompressionResult> increasePdfSize({
    required String pdfPath,
    required String displayName,
    double scaleFactor = 2.5,
    int? minTargetBytes,
    required void Function(String status) onStatus,
    required bool Function() isCancelled,
  }) async {
    final initialScale = scaleFactor.clamp(1.5, 4.0);
    var best = await _rebuildPdf(
      pdfPath: pdfPath,
      displayName: displayName,
      maxDimension: 2800.0,
      scale: initialScale,
      jpegQuality: 96,
      suffix: 'upscaled',
      onStatus: onStatus,
      isCancelled: isCancelled,
    );
    if (minTargetBytes == null || best.compressedSizeBytes >= minTargetBytes) {
      return best;
    }

    for (final step in [
      (maxDim: 3200.0, scale: math.max(initialScale, 3.2), quality: 100),
      (maxDim: 3600.0, scale: 4.0, quality: 100),
    ]) {
      if (isCancelled()) throw const ConversionCancelled();
      final candidate = await _rebuildPdf(
        pdfPath: pdfPath,
        displayName: displayName,
        maxDimension: step.maxDim,
        scale: step.scale,
        jpegQuality: step.quality,
        suffix: 'upscaled',
        onStatus: onStatus,
        isCancelled: isCancelled,
      );
      if (candidate.compressedSizeBytes > best.compressedSizeBytes) {
        best = candidate;
      }
      if (best.compressedSizeBytes >= minTargetBytes) {
        return best;
      }
    }
    return best;
  }

  Future<PdfCompressionResult> _rebuildPdf({
    required String pdfPath,
    required String displayName,
    required double maxDimension,
    required double scale,
    required int jpegQuality,
    required String suffix,
    required void Function(String status) onStatus,
    required bool Function() isCancelled,
  }) async {
    final sourceFile = File(pdfPath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Selected PDF file does not exist.');
    }
    final originalSize = await sourceFile.length();

    onStatus('opening_pdf');
    final document = await pdf_reader.PdfDocument.openFile(pdfPath);
    try {
      final totalPages = document.pages.length;
      if (totalPages == 0) {
        throw const FormatException('The selected PDF has no pages.');
      }

      final outputPdf = pw.Document();
      for (var i = 0; i < totalPages; i++) {
        if (isCancelled()) throw const ConversionCancelled();
        final pageNumber = i + 1;
        onStatus('compressing_pdf_page|$pageNumber|$totalPages');

        final page = document.pages[i];
        final jpegBytes = await _renderPageAsJpeg(
          page,
          maxDimension: maxDimension,
          scale: scale,
          jpegQuality: jpegQuality,
        );
        final pageFormat = PdfPageFormat(
          math.max(72.0, page.width),
          math.max(72.0, page.height),
        );
        final pdfImage = pw.MemoryImage(jpegBytes);
        outputPdf.addPage(
          pw.Page(
            pageFormat: pageFormat,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Center(
              child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
            ),
          ),
        );
      }

      if (isCancelled()) throw const ConversionCancelled();
      onStatus('building_pdf');
      final rebuiltBytes = Uint8List.fromList(await outputPdf.save());

      final baseName =
          displayName
              .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
              .trim();
      final safeBase = baseName.isEmpty ? 'document' : baseName;

      return PdfCompressionResult(
        bytes: rebuiltBytes,
        fileName: '${safeBase}_$suffix.pdf',
        originalSizeBytes: originalSize,
        compressedSizeBytes: rebuiltBytes.length,
        pageCount: totalPages,
      );
    } finally {
      await document.dispose();
    }
  }

  Future<Uint8List> _renderPageAsJpeg(
    pdf_reader.PdfPage page, {
    required double maxDimension,
    required double scale,
    required int jpegQuality,
  }) async {
    final maxDim = math.max(page.width, page.height);
    final effectiveScale =
        maxDim > 0 ? math.min(scale, maxDimension / maxDim) : scale;
    final width = math.max(1.0, page.width * effectiveScale);
    final height = math.max(1.0, page.height * effectiveScale);

    final rendered = await page.render(
      fullWidth: width,
      fullHeight: height,
      backgroundColor: Colors.white,
    );
    if (rendered == null) {
      throw const FormatException('A PDF page could not be rendered.');
    }

    ui.Image? uiImage;
    late final Uint8List rgbaBytes;
    late final int imgWidth;
    late final int imgHeight;
    try {
      uiImage = await rendered.createImage();
      imgWidth = uiImage.width;
      imgHeight = uiImage.height;
      final byteData = await uiImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) {
        throw const FormatException('A PDF page could not be encoded.');
      }
      rgbaBytes = byteData.buffer.asUint8List();
    } finally {
      uiImage?.dispose();
      rendered.dispose();
    }

    return compute(_encodeRgbaToJpeg, (
      rgba: rgbaBytes,
      width: imgWidth,
      height: imgHeight,
      quality: jpegQuality,
    ));
  }
}

typedef _RgbaEncodeInput =
    ({Uint8List rgba, int width, int height, int quality});

Uint8List _encodeRgbaToJpeg(_RgbaEncodeInput input) {
  final image = img.Image.fromBytes(
    width: input.width,
    height: input.height,
    bytes: input.rgba.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(img.encodeJpg(image, quality: input.quality));
}
