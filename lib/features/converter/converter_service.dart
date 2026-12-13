import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../core/docx/docx_writer.dart';
import '../../platform/ocr_engine.dart';

class ConversionResult {
  const ConversionResult({
    required this.docxBytes,
    required this.paragraphCount,
    required this.pageCount,
  });

  final Uint8List docxBytes;
  final int paragraphCount;
  final int pageCount;
}

class ConverterService {
  ConverterService({OcrEngine? ocrEngine}) : _ocrEngine = ocrEngine;

  OcrEngine? _ocrEngine;

  OcrEngine get _engine => _ocrEngine ??= OcrEngine.create();

  Future<ConversionResult> convertImageToDocx({
    required String imagePath,
    required void Function(String status) onStatus,
  }) async {
    onStatus('Reading text offline...');
    final paragraphs = await _engine.recognizeImage(imagePath);
    if (paragraphs.isEmpty) {
      return ConversionResult(
        docxBytes: Uint8List(0),
        paragraphCount: 0,
        pageCount: 1,
      );
    }

    onStatus('Building Word (.docx) document...');
    final bytes = await compute(buildDocx, paragraphs);
    return ConversionResult(
      docxBytes: bytes,
      paragraphCount: paragraphs.length,
      pageCount: 1,
    );
  }

  Future<ConversionResult> convertPdfToDocx({
    required String pdfPath,
    required void Function(String status) onStatus,
  }) async {
    onStatus('Opening PDF...');
    final document = await PdfDocument.openFile(pdfPath);
    final tempDir = await getTemporaryDirectory();

    try {
      final pages = document.pages;
      final totalPages = pages.length;
      if (totalPages == 0) {
        return ConversionResult(
          docxBytes: Uint8List(0),
          paragraphCount: 0,
          pageCount: 0,
        );
      }

      final blocks = <DocxBlock>[];
      var totalParagraphs = 0;

      for (var i = 0; i < totalPages; i++) {
        final pageNumber = i + 1;
        onStatus('Page $pageNumber of $totalPages: extracting text...');
        final page = pages[i];

        final pageText = await page.loadText();
        final extractedParagraphs = pageText.fullText
            .split(RegExp(r'\r?\n'))
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList();

        List<String> pageParagraphs;
        if (extractedParagraphs.isNotEmpty) {
          pageParagraphs = extractedParagraphs;
        } else {
          onStatus('Page $pageNumber of $totalPages: running offline OCR...');
          pageParagraphs = await _ocrPdfPage(
            page: page,
            tempDir: tempDir,
            pageNumber: pageNumber,
          );
        }

        if (i > 0) {
          blocks.add(const DocxPageBreak());
        }

        for (final p in pageParagraphs) {
          blocks.add(DocxParagraph(p));
          totalParagraphs++;
        }
      }

      if (totalParagraphs == 0) {
        return ConversionResult(
          docxBytes: Uint8List(0),
          paragraphCount: 0,
          pageCount: totalPages,
        );
      }

      onStatus('Building Word (.docx) document...');
      final bytes = await compute(buildDocxFromBlocks, DocxDocument(blocks));
      return ConversionResult(
        docxBytes: bytes,
        paragraphCount: totalParagraphs,
        pageCount: totalPages,
      );
    } finally {
      await document.dispose();
    }
  }

  Future<List<String>> _ocrPdfPage({
    required PdfPage page,
    required Directory tempDir,
    required int pageNumber,
  }) async {
    // Target ~216 DPI (3x of 72pt) while capping max dimension at 2800px to keep memory low.
    final maxDim = math.max(page.width, page.height);
    final scale = maxDim > 0 ? math.min(3.0, 2800.0 / maxDim) : 2.0;
    final targetWidth = math.max(1.0, page.width * scale);
    final targetHeight = math.max(1.0, page.height * scale);

    final pdfImage = await page.render(
      fullWidth: targetWidth,
      fullHeight: targetHeight,
      backgroundColor: Colors.white,
    );
    if (pdfImage == null) return const [];

    ui.Image? uiImage;
    Uint8List? pngBytes;
    try {
      uiImage = await pdfImage.createImage();
      final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
      pngBytes = byteData?.buffer.asUint8List();
    } finally {
      uiImage?.dispose();
      pdfImage.dispose();
    }

    if (pngBytes == null || pngBytes.isEmpty) return const [];

    final tempFile = File(
      '${tempDir.path}/docuoffline_page_${pageNumber}_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    try {
      await tempFile.writeAsBytes(pngBytes, flush: true);
      return await _engine.recognizeImage(tempFile.path);
    } finally {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }
}
