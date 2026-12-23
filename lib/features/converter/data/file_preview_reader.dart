import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'docx_text_reader.dart';

enum FilePreviewKind {
  pdf,
  image,
  text,
  presentation,
  spreadsheet,
  archive,
  unsupported,
  tooLarge,
}

class FilePreviewSection {
  const FilePreviewSection({required this.number, required this.text});

  final int number;
  final String text;
}

class FilePreviewArchiveEntry {
  const FilePreviewArchiveEntry({
    required this.relativePath,
    required this.sizeBytes,
  });

  final String relativePath;
  final int sizeBytes;
}

class FilePreviewContent {
  const FilePreviewContent({
    required this.kind,
    this.text,
    this.sections = const [],
    this.archiveEntries = const [],
    this.pdfBytes,
  });

  final FilePreviewKind kind;
  final String? text;
  final List<FilePreviewSection> sections;
  final List<FilePreviewArchiveEntry> archiveEntries;
  final Uint8List? pdfBytes;
}

class FilePreviewReader {
  static const _maximumTextBytes = 16 * 1024 * 1024;
  static const _maximumArchiveBytes = 64 * 1024 * 1024;
  static const _imageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
    'heic',
    'heif',
  };
  static const _textExtensions = {
    'txt',
    'md',
    'csv',
    'tsv',
    'log',
    'json',
    'xml',
    'html',
    'htm',
    'yaml',
    'yml',
    'ini',
    'rtf',
  };

  Future<FilePreviewContent> read({
    required String path,
    required String displayName,
    required String mimeType,
  }) async {
    final extension = _extension(displayName);
    if (extension == 'pdf' || mimeType == 'application/pdf') {
      return const FilePreviewContent(kind: FilePreviewKind.pdf);
    }
    if (_imageExtensions.contains(extension) || mimeType.startsWith('image/')) {
      return const FilePreviewContent(kind: FilePreviewKind.image);
    }

    switch (extension) {
      case 'docx':
        final paragraphs = await DocxTextReader().readFile(path);
        return FilePreviewContent(
          kind: FilePreviewKind.text,
          text: paragraphs.join('\n\n'),
        );
      case 'pptx':
        return _readPresentation(path);
      case 'xlsx':
        return _readSpreadsheet(path);
      case 'pages':
      case 'numbers':
      case 'key':
        return _readIWorkPreview(path);
    }

    if (_isArchiveName(displayName) ||
        mimeType == 'application/zip' ||
        mimeType == 'application/gzip' ||
        mimeType == 'application/x-tar') {
      return _readArchivePreview(path, displayName);
    }

    if (_textExtensions.contains(extension) ||
        mimeType.startsWith('text/') ||
        mimeType == 'application/json' ||
        mimeType == 'application/xml') {
      final file = File(path);
      if (await file.length() > _maximumTextBytes) {
        return const FilePreviewContent(kind: FilePreviewKind.tooLarge);
      }
      var text = utf8.decode(await file.readAsBytes(), allowMalformed: true);
      if (extension == 'rtf') text = _stripRtf(text);
      return FilePreviewContent(kind: FilePreviewKind.text, text: text);
    }

    return const FilePreviewContent(kind: FilePreviewKind.unsupported);
  }

  static String mimeTypeForName(String name) {
    final extension = _extension(name);
    return switch (extension) {
      'pdf' => 'application/pdf',
      'doc' => 'application/msword',
      'docx' =>
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'ppt' => 'application/vnd.ms-powerpoint',
      'pptx' =>
        'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'xls' => 'application/vnd.ms-excel',
      'xlsx' =>
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'pages' => 'application/vnd.apple.pages',
      'numbers' => 'application/vnd.apple.numbers',
      'key' => 'application/vnd.apple.keynote',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'bmp' => 'image/bmp',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      'txt' || 'md' || 'csv' || 'tsv' || 'log' || 'rtf' => 'text/plain',
      'json' => 'application/json',
      'xml' => 'application/xml',
      'html' || 'htm' => 'text/html',
      'zip' => 'application/zip',
      'gz' || 'tgz' => 'application/gzip',
      'tar' => 'application/x-tar',
      'bz2' || 'tbz2' => 'application/x-bzip2',
      _ => 'application/octet-stream',
    };
  }

  Future<FilePreviewContent> _readPresentation(String path) async {
    final archive = await _readArchive(path);
    if (archive == null) {
      return const FilePreviewContent(kind: FilePreviewKind.tooLarge);
    }
    final slideFiles =
        archive.files
            .where(
              (file) =>
                  RegExp(r'^ppt/slides/slide\d+\.xml$').hasMatch(file.name),
            )
            .toList()
          ..sort(
            (left, right) => _numberInName(
              left.name,
              RegExp(r'slide(\d+)'),
            ).compareTo(_numberInName(right.name, RegExp(r'slide(\d+)'))),
          );
    if (slideFiles.isEmpty) {
      return const FilePreviewContent(kind: FilePreviewKind.unsupported);
    }
    final sections = <FilePreviewSection>[];
    for (final slide in slideFiles) {
      final number = _numberInName(slide.name, RegExp(r'slide(\d+)'));
      final document = _parseXml(slide.content as List<int>);
      final paragraphs =
          document
              .findAllElements('a:p')
              .map(
                (paragraph) =>
                    paragraph
                        .findAllElements('a:t')
                        .map((node) => node.innerText)
                        .join(),
              )
              .where((paragraph) => paragraph.trim().isNotEmpty)
              .toList();
      sections.add(
        FilePreviewSection(number: number, text: paragraphs.join('\n')),
      );
    }
    return FilePreviewContent(
      kind: FilePreviewKind.presentation,
      sections: sections,
    );
  }

  Future<FilePreviewContent> _readSpreadsheet(String path) async {
    final archive = await _readArchive(path);
    if (archive == null) {
      return const FilePreviewContent(kind: FilePreviewKind.tooLarge);
    }
    final sharedStringsFile = _findFile(archive, 'xl/sharedStrings.xml');
    final sharedStrings =
        sharedStringsFile == null
            ? const <String>[]
            : _parseXml(sharedStringsFile.content as List<int>)
                .findAllElements('si')
                .map(
                  (item) =>
                      item
                          .findAllElements('t')
                          .map((node) => node.innerText)
                          .join(),
                )
                .toList();
    final sheets =
        archive.files
            .where(
              (file) =>
                  RegExp(r'^xl/worksheets/sheet\d+\.xml$').hasMatch(file.name),
            )
            .toList()
          ..sort(
            (left, right) => _numberInName(
              left.name,
              RegExp(r'sheet(\d+)'),
            ).compareTo(_numberInName(right.name, RegExp(r'sheet(\d+)'))),
          );
    if (sheets.isEmpty) {
      return const FilePreviewContent(kind: FilePreviewKind.unsupported);
    }

    final sections = <FilePreviewSection>[];
    for (final sheet in sheets) {
      final number = _numberInName(sheet.name, RegExp(r'sheet(\d+)'));
      final document = _parseXml(sheet.content as List<int>);
      final rows = <String>[];
      for (final row in document.findAllElements('row')) {
        final cells = <int, String>{};
        for (final cell in row.findElements('c')) {
          final index = _columnIndex(cell.getAttribute('r'));
          final type = cell.getAttribute('t');
          final value =
              type == 's'
                  ? _sharedString(cell, sharedStrings)
                  : type == 'inlineStr'
                  ? cell
                      .findAllElements('t')
                      .map((node) => node.innerText)
                      .join()
                  : cell.getElement('v')?.innerText ?? '';
          cells[index] = value;
        }
        if (cells.isEmpty) continue;
        final lastColumn = cells.keys.reduce(
          (left, right) => left > right ? left : right,
        );
        final values = List<String>.filled(lastColumn + 1, '');
        for (final entry in cells.entries) {
          values[entry.key] = entry.value;
        }
        rows.add(values.join('\t'));
      }
      sections.add(FilePreviewSection(number: number, text: rows.join('\n')));
    }
    return FilePreviewContent(
      kind: FilePreviewKind.spreadsheet,
      sections: sections,
    );
  }

  Future<FilePreviewContent> _readIWorkPreview(String path) async {
    final archive = await _readArchive(path);
    if (archive == null) {
      return const FilePreviewContent(kind: FilePreviewKind.tooLarge);
    }
    final preview = _findFile(archive, 'quicklook/preview.pdf');
    if (preview == null) {
      return const FilePreviewContent(kind: FilePreviewKind.unsupported);
    }
    return FilePreviewContent(
      kind: FilePreviewKind.pdf,
      pdfBytes: Uint8List.fromList(preview.content as List<int>),
    );
  }

  static bool _isArchiveName(String name) {
    final lower = name.toLowerCase();
    return lower.endsWith('.zip') ||
        lower.endsWith('.tar') ||
        lower.endsWith('.tar.gz') ||
        lower.endsWith('.tgz') ||
        lower.endsWith('.gz') ||
        lower.endsWith('.tar.bz2') ||
        lower.endsWith('.tbz2') ||
        lower.endsWith('.bz2');
  }

  Future<FilePreviewContent> _readArchivePreview(
    String path,
    String displayName,
  ) async {
    final file = File(path);
    if (await file.length() > _maximumArchiveBytes) {
      return const FilePreviewContent(kind: FilePreviewKind.tooLarge);
    }
    final bytes = await file.readAsBytes();
    final lower = displayName.toLowerCase();
    if (lower.endsWith('.zip')) {
      final archive = ZipDecoder().decodeBytes(bytes);
      return FilePreviewContent(
        kind: FilePreviewKind.archive,
        archiveEntries:
            archive.files
                .where((entry) => entry.isFile)
                .map(
                  (entry) => FilePreviewArchiveEntry(
                    relativePath: entry.name,
                    sizeBytes: entry.size,
                  ),
                )
                .toList(),
      );
    }
    if (lower.endsWith('.tar.gz') || lower.endsWith('.tgz')) {
      final archive = TarDecoder().decodeBytes(GZipDecoder().decodeBytes(bytes));
      return FilePreviewContent(
        kind: FilePreviewKind.archive,
        archiveEntries:
            archive.files
                .where((entry) => entry.isFile)
                .map(
                  (entry) => FilePreviewArchiveEntry(
                    relativePath: entry.name,
                    sizeBytes: entry.size,
                  ),
                )
                .toList(),
      );
    }
    if (lower.endsWith('.tar.bz2') || lower.endsWith('.tbz2')) {
      final archive = TarDecoder().decodeBytes(
        BZip2Decoder().decodeBytes(bytes),
      );
      return FilePreviewContent(
        kind: FilePreviewKind.archive,
        archiveEntries:
            archive.files
                .where((entry) => entry.isFile)
                .map(
                  (entry) => FilePreviewArchiveEntry(
                    relativePath: entry.name,
                    sizeBytes: entry.size,
                  ),
                )
                .toList(),
      );
    }
    if (lower.endsWith('.tar')) {
      final archive = TarDecoder().decodeBytes(bytes);
      return FilePreviewContent(
        kind: FilePreviewKind.archive,
        archiveEntries:
            archive.files
                .where((entry) => entry.isFile)
                .map(
                  (entry) => FilePreviewArchiveEntry(
                    relativePath: entry.name,
                    sizeBytes: entry.size,
                  ),
                )
                .toList(),
      );
    }
    final decompressed =
        lower.endsWith('.gz')
            ? GZipDecoder().decodeBytes(bytes)
            : BZip2Decoder().decodeBytes(bytes);
    final innerName = displayName.replaceAll(
      RegExp(r'\.(gz|bz2)$', caseSensitive: false),
      '',
    );
    return FilePreviewContent(
      kind: FilePreviewKind.archive,
      archiveEntries: [
        FilePreviewArchiveEntry(
          relativePath: innerName.isEmpty ? displayName : innerName,
          sizeBytes: decompressed.length,
        ),
      ],
    );
  }

  Future<Archive?> _readArchive(String path) async {
    final file = File(path);
    if (await file.length() > _maximumArchiveBytes) return null;
    return ZipDecoder().decodeBytes(await file.readAsBytes());
  }

  ArchiveFile? _findFile(Archive archive, String name) {
    final normalizedName = name.toLowerCase();
    for (final file in archive.files) {
      if (file.name.toLowerCase().endsWith(normalizedName)) return file;
    }
    return null;
  }

  XmlDocument _parseXml(List<int> bytes) =>
      XmlDocument.parse(utf8.decode(bytes, allowMalformed: true));

  String _sharedString(XmlElement cell, List<String> sharedStrings) {
    final index = int.tryParse(cell.getElement('v')?.innerText ?? '');
    return index != null && index >= 0 && index < sharedStrings.length
        ? sharedStrings[index]
        : '';
  }

  int _columnIndex(String? reference) {
    final letters = RegExp(r'^[A-Za-z]+').firstMatch(reference ?? '')?.group(0);
    if (letters == null) return 0;
    var column = 0;
    for (final unit in letters.toUpperCase().codeUnits) {
      column = column * 26 + unit - 64;
    }
    return column - 1;
  }

  int _numberInName(String name, RegExp pattern) =>
      int.tryParse(pattern.firstMatch(name)?.group(1) ?? '') ?? 0;

  static String _extension(String name) =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  String _stripRtf(String text) =>
      text
          .replaceAll(RegExp(r"\\'[0-9a-fA-F]{2}"), '')
          .replaceAll(RegExp(r'\\[a-zA-Z]+-?\d* ?'), '')
          .replaceAll(RegExp(r'[{}]'), '')
          .replaceAll(r'\~', ' ')
          .trim();
}
