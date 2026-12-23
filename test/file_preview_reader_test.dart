import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:docuoffline/core/docx/docx_writer.dart';
import 'package:docuoffline/features/converter/data/file_preview_reader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late FilePreviewReader reader;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('docuoffline_preview_');
    reader = FilePreviewReader();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('reads DOCX text locally', () async {
    final file = File('${directory.path}/sample.docx');
    await file.writeAsBytes(buildDocx(['First paragraph', 'Second paragraph']));

    final preview = await reader.read(
      path: file.path,
      displayName: 'sample.docx',
      mimeType: FilePreviewReader.mimeTypeForName(file.path),
    );

    expect(preview.kind, FilePreviewKind.text);
    expect(preview.text, 'First paragraph\n\nSecond paragraph');
  });

  test('extracts text from PPTX slides', () async {
    final file = File('${directory.path}/sample.pptx');
    await file.writeAsBytes(
      _archiveBytes({
        'ppt/slides/slide1.xml':
            '<p:sld xmlns:p="p" xmlns:a="a"><a:p><a:r><a:t>Slide text</a:t></a:r></a:p></p:sld>',
      }),
    );

    final preview = await reader.read(
      path: file.path,
      displayName: 'sample.pptx',
      mimeType: FilePreviewReader.mimeTypeForName(file.path),
    );

    expect(preview.kind, FilePreviewKind.presentation);
    expect(preview.sections.single.number, 1);
    expect(preview.sections.single.text, 'Slide text');
  });

  test('extracts shared and inline cells from XLSX sheets', () async {
    final file = File('${directory.path}/sample.xlsx');
    await file.writeAsBytes(
      _archiveBytes({
        'xl/sharedStrings.xml': '<sst xmlns="x"><si><t>Heading</t></si></sst>',
        'xl/worksheets/sheet1.xml':
            '<worksheet xmlns="x"><sheetData><row r="1"><c r="A1" t="s"><v>0</v></c><c r="C1" t="inlineStr"><is><t>Value</t></is></c></row></sheetData></worksheet>',
      }),
    );

    final preview = await reader.read(
      path: file.path,
      displayName: 'sample.xlsx',
      mimeType: FilePreviewReader.mimeTypeForName(file.path),
    );

    expect(preview.kind, FilePreviewKind.spreadsheet);
    expect(preview.sections.single.text, 'Heading\t\tValue');
  });

  test('uses embedded QuickLook PDF when present in an iWork file', () async {
    const pdfBytes = [37, 80, 68, 70, 45, 49];
    final file = File('${directory.path}/sample.pages');
    await file.writeAsBytes(
      _archiveBytes({'QuickLook/Preview.pdf': String.fromCharCodes(pdfBytes)}),
    );

    final preview = await reader.read(
      path: file.path,
      displayName: 'sample.pages',
      mimeType: FilePreviewReader.mimeTypeForName(file.path),
    );

    expect(preview.kind, FilePreviewKind.pdf);
    expect(preview.pdfBytes, Uint8List.fromList(pdfBytes));
  });

  test('lists entries inside ZIP archives for preview', () async {
    final file = File('${directory.path}/bundle.zip');
    await file.writeAsBytes(
      _archiveBytes({'notes.txt': 'hello', 'docs/readme.md': 'world'}),
    );

    final preview = await reader.read(
      path: file.path,
      displayName: 'bundle.zip',
      mimeType: FilePreviewReader.mimeTypeForName(file.path),
    );

    expect(preview.kind, FilePreviewKind.archive);
    expect(preview.archiveEntries.map((e) => e.relativePath), [
      'notes.txt',
      'docs/readme.md',
    ]);
  });

  test('reports unsupported formats for external-app fallback', () async {
    final file = File('${directory.path}/sample.doc');
    await file.writeAsString('legacy document');

    final preview = await reader.read(
      path: file.path,
      displayName: 'sample.doc',
      mimeType: FilePreviewReader.mimeTypeForName(file.path),
    );

    expect(preview.kind, FilePreviewKind.unsupported);
  });
}

List<int> _archiveBytes(Map<String, String> files) {
  final archive = Archive();
  for (final entry in files.entries) {
    final bytes = utf8.encode(entry.value);
    archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive);
}
