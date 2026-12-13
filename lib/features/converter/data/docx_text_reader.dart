import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

class DocxTextReader {
  Future<List<String>> readFile(String path) async {
    final archive = ZipDecoder().decodeBytes(await File(path).readAsBytes());
    ArchiveFile? documentFile;
    for (final file in archive.files) {
      if (file.name == 'word/document.xml') {
        documentFile = file;
        break;
      }
    }
    if (documentFile == null) {
      throw const FormatException('This DOCX file is not valid.');
    }
    final document = XmlDocument.parse(
      utf8.decode(documentFile.content as List<int>),
    );
    return document
        .findAllElements('w:p')
        .map(
          (paragraph) =>
              paragraph
                  .findAllElements('w:t')
                  .map((node) => node.innerText)
                  .join(),
        )
        .map((paragraph) => paragraph.trim())
        .where((paragraph) => paragraph.isNotEmpty)
        .toList();
  }
}
