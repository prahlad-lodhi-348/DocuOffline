import 'dart:io';

import 'package:docuoffline/core/docx/docx_writer.dart';
import 'package:docuoffline/features/converter/converter_service.dart';
import 'package:docuoffline/features/converter/domain/converter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const supported = {
    ConversionFormat.image: {
      ConversionFormat.docx,
      ConversionFormat.pdf,
      ConversionFormat.txt,
    },
    ConversionFormat.pdf: {
      ConversionFormat.docx,
      ConversionFormat.txt,
      ConversionFormat.jpg,
      ConversionFormat.png,
    },
    ConversionFormat.docx: {ConversionFormat.pdf, ConversionFormat.txt},
    ConversionFormat.txt: {ConversionFormat.docx, ConversionFormat.pdf},
    ConversionFormat.jpg: <ConversionFormat>{},
    ConversionFormat.png: <ConversionFormat>{},
  };

  test('canConvert matches the supported conversion matrix', () {
    final converter = ConverterService();
    for (final from in ConversionFormat.values) {
      for (final to in ConversionFormat.values) {
        expect(
          converter.canConvert(from, to),
          supported[from]!.contains(to),
          reason: '${from.label} → ${to.label}',
        );
      }
    }
  });

  test('normalizes OCR text and removes adjacent duplicates', () {
    final normalized = ConverterService.normalizeRecognizedText([
      '  Invoice   number  ',
      'Invoice number',
      '',
      'Total: 125',
    ]);

    expect(normalized, ['Invoice number', 'Total: 125']);
  });

  test('prefers OCR for sparse PDF text and keeps stronger embedded text', () {
    final sparse = ConverterService.choosePreferredPdfText(
      ['Page'],
      ['Client Name', 'Invoice number 1042', 'Total: 125'],
    );
    expect(sparse, ['Client Name', 'Invoice number 1042', 'Total: 125']);

    final searchable = ConverterService.choosePreferredPdfText(
      [
        'Annual report',
        'Revenue increased across all regions during the current year.',
      ],
      ['Annual report'],
    );
    expect(searchable, [
      'Annual report',
      'Revenue increased across all regions during the current year.',
    ]);
  });

  test('converts plain text to DOCX and PDF entirely offline', () async {
    final directory = await Directory.systemTemp.createTemp('docuoffline_');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('${directory.path}/notes.txt');
    await source.writeAsString('First paragraph\n\nSecond paragraph');
    final converter = ConverterService();
    const noCancel = false;

    final docx = await converter.convert(
      ConversionInput(
        path: source.path,
        displayName: 'notes.txt',
        format: ConversionFormat.txt,
      ),
      ConversionFormat.docx,
      onStatus: (_) {},
      isCancelled: () => noCancel,
    );
    expect(docx.artifacts.single.fileName, 'notes.docx');
    expect(docx.paragraphCount, 2);
    expect(docx.artifacts.single.bytes, isNotEmpty);

    final docxSource = File('${directory.path}/source.docx');
    await docxSource.writeAsBytes(buildDocx(['First paragraph', 'Second']));
    final text = await converter.convert(
      ConversionInput(
        path: docxSource.path,
        displayName: 'source.docx',
        format: ConversionFormat.docx,
      ),
      ConversionFormat.txt,
      onStatus: (_) {},
      isCancelled: () => noCancel,
    );
    expect(text.artifacts.single.fileName, 'source.txt');
    expect(text.paragraphCount, 2);
    expect(
      String.fromCharCodes(text.artifacts.single.bytes),
      'First paragraph\n\nSecond',
    );

    final pdf = await converter.convert(
      ConversionInput(
        path: source.path,
        displayName: 'notes.txt',
        format: ConversionFormat.txt,
      ),
      ConversionFormat.pdf,
      onStatus: (_) {},
      isCancelled: () => noCancel,
    );
    expect(pdf.artifacts.single.mimeType, 'application/pdf');
    expect(pdf.artifacts.single.bytes.take(5), [37, 80, 68, 70, 45]);
  });
}
