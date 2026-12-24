import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as image_codec;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart' as pdf_reader;
import 'package:path_provider/path_provider.dart';

import '../../core/docx/docx_writer.dart';
import '../../platform/ocr_engine.dart';
import 'data/docx_text_reader.dart';
import 'domain/converter.dart';

class ConversionCancelled implements Exception {
  const ConversionCancelled();
}

class ConverterService implements Converter {
  ConverterService({OcrEngine? ocrEngine}) : _ocrEngine = ocrEngine;

  OcrEngine? _ocrEngine;

  OcrEngine get _engine => _ocrEngine ??= OcrEngine.create();

  static List<String> normalizeRecognizedText(List<String> lines) {
    final normalized = <String>[];
    for (final rawLine in lines) {
      final line =
          rawLine
              .replaceAll('\r\n', '\n')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
      if (line.isEmpty || (normalized.isNotEmpty && normalized.last == line)) {
        continue;
      }
      normalized.add(line);
    }
    return normalized;
  }

  static List<String> choosePreferredPdfText(
    List<String> extracted,
    List<String> recognized,
  ) {
    final embedded = normalizeRecognizedText(extracted);
    final ocr = normalizeRecognizedText(recognized);
    if (ocr.isEmpty) return embedded;
    if (embedded.isEmpty) return ocr;

    final embeddedText = embedded.join('\n');
    final ocrText = ocr.join('\n');
    final embeddedScore = _textQualityScore(embeddedText);
    final ocrScore = _textQualityScore(ocrText);
    final embeddedLength = _alphanumericLength(embeddedText);
    final ocrLength = _alphanumericLength(ocrText);

    if ((embeddedLength < 40 &&
            ocrLength >= embeddedLength * 0.75 &&
            ocrScore >= embeddedScore) ||
        (ocrScore > embeddedScore * 1.15 &&
            ocrLength >= embeddedLength * 0.75)) {
      return ocr;
    }
    return embedded;
  }

  static int _alphanumericLength(String text) =>
      RegExp(r'[^\W_]', unicode: true).allMatches(text).length;

  static double _textQualityScore(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) return 0;
    final alphanumeric = _alphanumericLength(normalized);
    final wordCount =
        normalized
            .split(RegExp(r'\s+'))
            .where((word) => word.isNotEmpty)
            .length;
    final suspicious =
        RegExp(
          r'[\uFFFD\u0000-\u0008\u000B\u000C\u000E-\u001F]',
        ).allMatches(normalized).length;
    final printable =
        normalized.runes
            .where((rune) => rune >= 32 || rune == 10 || rune == 13)
            .length;
    final printableRatio = printable == 0 ? 0.0 : printable / normalized.length;
    return alphanumeric + wordCount * 2 + printableRatio * 20 - suspicious * 20;
  }

  @override
  bool canConvert(ConversionFormat from, ConversionFormat to) {
    return switch (from) {
      ConversionFormat.image =>
        to == ConversionFormat.docx ||
            to == ConversionFormat.pdf ||
            to == ConversionFormat.txt,
      ConversionFormat.pdf =>
        to == ConversionFormat.docx ||
            to == ConversionFormat.txt ||
            to == ConversionFormat.jpg ||
            to == ConversionFormat.png,
      ConversionFormat.docx =>
        to == ConversionFormat.pdf || to == ConversionFormat.txt,
      ConversionFormat.txt =>
        to == ConversionFormat.docx || to == ConversionFormat.pdf,
      ConversionFormat.jpg || ConversionFormat.png => false,
    };
  }

  @override
  Future<ConversionResult> convert(
    ConversionInput input,
    ConversionFormat to, {
    required void Function(String status) onStatus,
    required bool Function() isCancelled,
  }) async {
    if (!canConvert(input.format, to)) {
      throw UnsupportedError(
        '${input.format.label} to ${to.label} is not supported.',
      );
    }

    if (to == ConversionFormat.jpg || to == ConversionFormat.png) {
      final images = await _renderPdfImages(input, to, onStatus, isCancelled);
      return ConversionResult(
        artifacts: images,
        paragraphCount: 0,
        pageCount: images.length,
      );
    }

    if (input.format == ConversionFormat.pdf && to == ConversionFormat.docx) {
      final pages = await _readPdfPages(input.path, onStatus, isCancelled);
      final paragraphs = pages.expand((page) => page).length;
      if (paragraphs == 0) {
        return const ConversionResult(
          artifacts: [],
          paragraphCount: 0,
          pageCount: 0,
        );
      }
      onStatus('building_docx');
      final blocks = <DocxBlock>[];
      for (var index = 0; index < pages.length; index++) {
        if (index > 0) blocks.add(const DocxPageBreak());
        blocks.addAll(pages[index].map(DocxParagraph.new));
      }
      return ConversionResult(
        artifacts: [
          ConvertedArtifact(
            bytes: await compute(buildDocxFromBlocks, DocxDocument(blocks)),
            fileName: '${_baseName(input.displayName)}.docx',
            mimeType: ConversionFormat.docx.mimeType,
          ),
        ],
        paragraphCount: paragraphs,
        pageCount: pages.length,
      );
    }

    final paragraphs = switch (input.format) {
      ConversionFormat.image => await _recognizeImage(input, onStatus),
      ConversionFormat.pdf => await _readPdf(input.path, onStatus, isCancelled),
      ConversionFormat.docx => await DocxTextReader().readFile(input.path),
      ConversionFormat.txt => await _readText(input.path),
      ConversionFormat.jpg || ConversionFormat.png =>
        throw UnsupportedError('This format is an output format only.'),
    };
    _checkCancelled(isCancelled);

    if (paragraphs.isEmpty &&
        to != ConversionFormat.jpg &&
        to != ConversionFormat.png) {
      return const ConversionResult(
        artifacts: [],
        paragraphCount: 0,
        pageCount: 0,
      );
    }

    final baseName = _baseName(input.displayName);
    final artifact = switch (to) {
      ConversionFormat.docx => ConvertedArtifact(
        bytes: await compute(buildDocx, paragraphs),
        fileName: '$baseName.docx',
        mimeType: ConversionFormat.docx.mimeType,
      ),
      ConversionFormat.txt => ConvertedArtifact(
        bytes: Uint8List.fromList(utf8.encode(paragraphs.join('\n\n'))),
        fileName: '$baseName.txt',
        mimeType: ConversionFormat.txt.mimeType,
      ),
      ConversionFormat.pdf => await _createPdf(
        paragraphs,
        '$baseName.pdf',
        onStatus,
      ),
      ConversionFormat.image || ConversionFormat.jpg || ConversionFormat.png =>
        throw UnsupportedError('This format is not supported as an output.'),
    };

    return ConversionResult(
      artifacts: [artifact],
      paragraphCount: paragraphs.length,
      pageCount:
          input.format == ConversionFormat.pdf
              ? await _pdfPageCount(input.path)
              : math.max(1, (paragraphs.length / 35).ceil()),
    );
  }

  Future<List<String>> _recognizeImage(
    ConversionInput input,
    void Function(String) onStatus,
  ) async {
    onStatus('recognizing_image');
    final paragraphs = await _engine.recognizeImage(input.path);
    return normalizeRecognizedText(paragraphs);
  }

  Future<List<String>> _readText(String path) async {
    final contents = await File(path).readAsString();
    return normalizeRecognizedText(
      contents.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n'),
    );
  }

  Future<List<String>> _readPdf(
    String path,
    void Function(String) onStatus,
    bool Function() isCancelled,
  ) async {
    final pages = await _readPdfPages(path, onStatus, isCancelled);
    return pages.expand((page) => page).toList();
  }

  Future<List<List<String>>> _readPdfPages(
    String path,
    void Function(String) onStatus,
    bool Function() isCancelled,
  ) async {
    onStatus('opening_pdf');
    final document = await pdf_reader.PdfDocument.openFile(path);
    final tempDir = await getTemporaryDirectory();
    try {
      final pages = <List<String>>[];
      for (var index = 0; index < document.pages.length; index++) {
        _checkCancelled(isCancelled);
        final pageNumber = index + 1;
        final totalPages = document.pages.length;
        onStatus('extracting_page|$pageNumber|$totalPages');
        final page = document.pages[index];
        final text = await page.loadText();
        final embeddedParagraphs = normalizeRecognizedText(
          text.fullText
              .replaceAll('\r\n', '\n')
              .replaceAll('\r', '\n')
              .split('\n'),
        );
        var pageParagraphs = embeddedParagraphs;
        final shouldRunOcr =
            embeddedParagraphs.isEmpty ||
            _alphanumericLength(embeddedParagraphs.join('\n')) < 40;
        if (shouldRunOcr) {
          onStatus('ocr_page|$pageNumber|$totalPages');
          final recognized = await _ocrPdfPage(page, tempDir, pageNumber);
          pageParagraphs = choosePreferredPdfText(
            embeddedParagraphs,
            recognized,
          );
        }
        pages.add(pageParagraphs);
      }
      return pages;
    } finally {
      await document.dispose();
    }
  }

  Future<int> _pdfPageCount(String path) async {
    final document = await pdf_reader.PdfDocument.openFile(path);
    try {
      return document.pages.length;
    } finally {
      await document.dispose();
    }
  }

  Future<List<String>> _ocrPdfPage(
    pdf_reader.PdfPage page,
    Directory tempDir,
    int pageNumber,
  ) async {
    final png = await _renderPage(page);
    final tempFile = File(
      '${tempDir.path}/docuoffline_page_${pageNumber}_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    try {
      await tempFile.writeAsBytes(png, flush: true);
      final recognized = await _engine.recognizeImage(tempFile.path);
      return normalizeRecognizedText(recognized);
    } finally {
      if (await tempFile.exists()) await tempFile.delete();
    }
  }

  Future<List<ConvertedArtifact>> _renderPdfImages(
    ConversionInput input,
    ConversionFormat outputFormat,
    void Function(String) onStatus,
    bool Function() isCancelled,
  ) async {
    if (input.format != ConversionFormat.pdf) {
      throw UnsupportedError('Only PDF pages can be exported as images.');
    }
    final document = await pdf_reader.PdfDocument.openFile(input.path);
    final baseName = _baseName(input.displayName);
    try {
      final artifacts = <ConvertedArtifact>[];
      for (var index = 0; index < document.pages.length; index++) {
        _checkCancelled(isCancelled);
        onStatus('render_page|${index + 1}|${document.pages.length}');
        final png = await _renderPage(document.pages[index]);
        final bytes = png;
        if (outputFormat == ConversionFormat.jpg) {
          final decoded = image_codec.decodeImage(png);
          if (decoded == null) {
            throw const FormatException('A PDF page could not be encoded.');
          }
          artifacts.add(
            ConvertedArtifact(
              bytes: Uint8List.fromList(
                image_codec.encodeJpg(decoded, quality: 90),
              ),
              fileName: _imageFileName(
                baseName,
                index,
                document.pages.length,
                outputFormat,
              ),
              mimeType: outputFormat.mimeType,
            ),
          );
          continue;
        }
        final suffix =
            document.pages.length == 1
                ? ''
                : '_page_${(index + 1).toString().padLeft(3, '0')}';
        artifacts.add(
          ConvertedArtifact(
            bytes: bytes,
            fileName: '$baseName$suffix.${outputFormat.extension}',
            mimeType: outputFormat.mimeType,
          ),
        );
      }
      return artifacts;
    } finally {
      await document.dispose();
    }
  }

  String _imageFileName(
    String baseName,
    int pageIndex,
    int totalPages,
    ConversionFormat format,
  ) {
    final suffix =
        totalPages == 1
            ? ''
            : '_page_${(pageIndex + 1).toString().padLeft(3, '0')}';
    return '$baseName$suffix.${format.extension}';
  }

  Future<Uint8List> _renderPage(pdf_reader.PdfPage page) async {
    final maxDimension = math.max(page.width, page.height);
    final scale = maxDimension > 0 ? math.min(3.0, 2800.0 / maxDimension) : 2.0;
    final rendered = await page.render(
      fullWidth: math.max(1.0, page.width * scale),
      fullHeight: math.max(1.0, page.height * scale),
      backgroundColor: Colors.white,
    );
    if (rendered == null) {
      throw const FormatException('A PDF page could not be rendered.');
    }

    ui.Image? image;
    try {
      final renderedImage = await rendered.createImage();
      image = renderedImage;
      final data = await renderedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) {
        throw const FormatException('A PDF page could not be rendered.');
      }
      return data.buffer.asUint8List();
    } finally {
      image?.dispose();
      rendered.dispose();
    }
  }

  Future<ConvertedArtifact> _createPdf(
    List<String> paragraphs,
    String fileName,
    void Function(String) onStatus,
  ) async {
    onStatus('building_pdf');
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build:
            (_) =>
                paragraphs
                    .map(
                      (paragraph) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 8),
                        child: pw.Text(paragraph),
                      ),
                    )
                    .toList(),
      ),
    );
    return ConvertedArtifact(
      bytes: Uint8List.fromList(await document.save()),
      fileName: fileName,
      mimeType: ConversionFormat.pdf.mimeType,
    );
  }

  void _checkCancelled(bool Function() isCancelled) {
    if (isCancelled()) throw const ConversionCancelled();
  }

  String _baseName(String name) =>
      name.replaceAll(RegExp(r'\.[^.]+$'), '').trim().isEmpty
          ? 'converted'
          : name.replaceAll(RegExp(r'\.[^.]+$'), '').trim();
}
