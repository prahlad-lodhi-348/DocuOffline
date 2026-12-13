import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';

/// A block inside a `.docx` document.
sealed class DocxBlock {
  const DocxBlock();
}

/// A text paragraph with optional bold or heading styling.
class DocxParagraph extends DocxBlock {
  const DocxParagraph(
    this.text, {
    this.bold = false,
    this.headingLevel,
  });

  final String text;
  final bool bold;
  final int? headingLevel;
}

/// An explicit page break (`<w:br w:type="page"/>`).
class DocxPageBreak extends DocxBlock {
  const DocxPageBreak();
}

/// Container for blocks passed to [buildDocxFromBlocks] (safe for `compute()`).
class DocxDocument {
  const DocxDocument(this.blocks);

  final List<DocxBlock> blocks;
}

String _sanitizeXmlText(String input) {
  // Strip XML 1.0 disallowed control characters while keeping \t, \n, \r.
  return input.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
}

String _escapeXml(String s) => _sanitizeXmlText(s)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

String _renderRunProperties({bool bold = false, int? headingLevel}) {
  final isHeading = headingLevel != null && headingLevel > 0;
  if (!bold && !isHeading) return '';

  final parts = <String>[];
  if (bold || isHeading) {
    parts.add('<w:b/>');
  }
  if (headingLevel == 1) {
    parts.add('<w:sz w:val="32"/><w:szCs w:val="32"/>');
  } else if (headingLevel == 2) {
    parts.add('<w:sz w:val="26"/><w:szCs w:val="26"/>');
  } else if (headingLevel != null && headingLevel >= 3) {
    parts.add('<w:sz w:val="24"/><w:szCs w:val="24"/>');
  }
  return '<w:rPr>${parts.join()}</w:rPr>';
}

String _renderBlock(DocxBlock block) {
  switch (block) {
    case DocxPageBreak():
      return '<w:p><w:r><w:br w:type="page"/></w:r></w:p>';
    case DocxParagraph(:final text, :final bold, :final headingLevel):
      final rPr = _renderRunProperties(bold: bold, headingLevel: headingLevel);
      final pPr = (headingLevel != null && headingLevel > 0)
          ? '<w:pPr><w:keepNext/><w:spacing w:before="240" w:after="120"/></w:pPr>'
          : '';
      return '<w:p>$pPr<w:r>$rPr<w:t xml:space="preserve">${_escapeXml(text)}</w:t></w:r></w:p>';
  }
}

/// Builds a valid `.docx` file from plain [paragraphs].
Uint8List buildDocx(List<String> paragraphs) {
  return buildDocxFromBlocks(
    DocxDocument(paragraphs.map((p) => DocxParagraph(p)).toList()),
  );
}

/// Builds a valid `.docx` file from structured [DocxDocument] blocks.
Uint8List buildDocxFromBlocks(DocxDocument doc) {
  final body = doc.blocks.map(_renderBlock).join();

  const contentTypes = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '</Types>';

  const rels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
      '</Relationships>';

  final document = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:body>$body'
      '<w:sectPr>'
      '<w:pgSz w:w="12240" w:h="15840"/>'
      '<w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440"/>'
      '</w:sectPr>'
      '</w:body></w:document>';

  final archive = Archive();
  void add(String name, String content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }

  add('[Content_Types].xml', contentTypes);
  add('_rels/.rels', rels);
  add('word/document.xml', document);

  return Uint8List.fromList(ZipEncoder().encode(archive));
}
