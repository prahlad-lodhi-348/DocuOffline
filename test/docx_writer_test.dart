import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:docuoffline/core/docx/docx_writer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('buildDocx produces valid zip archive with expected OOXML parts', () {
    final bytes = buildDocx(['Hello & <World>', 'Line 2\x00with control']);
    final archive = ZipDecoder().decodeBytes(bytes);

    final names = archive.files.map((f) => f.name).toSet();
    expect(names, containsAll(['[Content_Types].xml', '_rels/.rels', 'word/document.xml']));

    final docFile = archive.files.firstWhere((f) => f.name == 'word/document.xml');
    final docXml = utf8.decode(docFile.content as List<int>);
    expect(docXml, contains('Hello &amp; &lt;World&gt;'));
    expect(docXml, contains('Line 2with control'));
    expect(docXml, isNot(contains('\x00')));
  });

  test('buildDocxFromBlocks supports headings, bold, and page breaks', () {
    final bytes = buildDocxFromBlocks(
      const DocxDocument([
        DocxParagraph('Document Title', headingLevel: 1),
        DocxParagraph('Bold text', bold: true),
        DocxPageBreak(),
        DocxParagraph('Page 2 text'),
      ]),
    );

    final archive = ZipDecoder().decodeBytes(bytes);
    final docFile = archive.files.firstWhere((f) => f.name == 'word/document.xml');
    final docXml = utf8.decode(docFile.content as List<int>);

    expect(docXml, contains('<w:sz w:val="32"/>'));
    expect(docXml, contains('<w:b/>'));
    expect(docXml, contains('<w:br w:type="page"/>'));
    expect(docXml, contains('Page 2 text'));
  });
}
