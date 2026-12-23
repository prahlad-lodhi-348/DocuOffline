import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../converter/data/file_preview_reader.dart';

/// Supported output formats for offline archive compression.
enum ArchiveOutputFormat {
  zip('zip', 'ZIP', 'application/zip'),
  tarGz('tar.gz', 'TAR.GZ', 'application/gzip'),
  gzip('gz', 'GZIP', 'application/gzip');

  const ArchiveOutputFormat(this.extension, this.label, this.mimeType);

  final String extension;
  final String label;
  final String mimeType;
}

/// Compression speed/ratio tradeoff for ZIP and GZIP archives.
enum ArchiveCompressionLevel {
  fast(DeflateLevel.bestSpeed),
  balanced(DeflateLevel.defaultCompression),
  maximum(DeflateLevel.bestCompression);

  const ArchiveCompressionLevel(this.deflateLevel);

  final int deflateLevel;
}

class ArchiveInputFile {
  const ArchiveInputFile({
    required this.path,
    required this.displayName,
    required this.sizeBytes,
  });

  final String path;
  final String displayName;
  final int sizeBytes;
}

class CompressedArchiveResult {
  const CompressedArchiveResult({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
    required this.originalSizeBytes,
    required this.compressedSizeBytes,
    required this.entryCount,
  });

  final Uint8List bytes;
  final String fileName;
  final String mimeType;
  final int originalSizeBytes;
  final int compressedSizeBytes;
  final int entryCount;
}

class ArchiveEntryInfo {
  const ArchiveEntryInfo({
    required this.relativePath,
    required this.displayName,
    required this.sizeBytes,
    required this.mimeType,
    this.extractedPath,
  });

  final String relativePath;
  final String displayName;
  final int sizeBytes;
  final String mimeType;
  final String? extractedPath;
}

class ArchiveInspectionResult {
  const ArchiveInspectionResult({
    required this.archiveName,
    required this.archiveSizeBytes,
    required this.totalUncompressedBytes,
    required this.entries,
    this.extractionDirectory,
  });

  final String archiveName;
  final int archiveSizeBytes;
  final int totalUncompressedBytes;
  final List<ArchiveEntryInfo> entries;
  final String? extractionDirectory;
}

class ArchivePasswordRequiredException implements Exception {
  const ArchivePasswordRequiredException([this.invalidPassword = false]);

  final bool invalidPassword;
}

class ArchiveTooLargeException implements Exception {
  const ArchiveTooLargeException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Offline archive compression and decompression backed by `archive` in a
/// background isolate (`compute`).
class ArchiveService {
  static const maxArchiveInputBytes = 120 * 1024 * 1024;
  static const maxTotalExtractedBytes = 250 * 1024 * 1024;
  static const maxEntryCount = 1000;

  static const supportedArchiveExtensions = [
    'zip',
    'tar',
    'gz',
    'tgz',
    'bz2',
    'tbz2',
  ];

  static bool isSupportedArchiveName(String fileName) {
    final lower = fileName.toLowerCase();
    return lower.endsWith('.zip') ||
        lower.endsWith('.tar') ||
        lower.endsWith('.tar.gz') ||
        lower.endsWith('.tgz') ||
        lower.endsWith('.gz') ||
        lower.endsWith('.tar.bz2') ||
        lower.endsWith('.tbz2') ||
        lower.endsWith('.bz2');
  }

  /// Compresses [files] into a single archive according to [format] and [level].
  Future<CompressedArchiveResult> compressFiles({
    required List<ArchiveInputFile> files,
    required ArchiveOutputFormat format,
    required ArchiveCompressionLevel level,
    required String archiveBaseName,
    String? password,
  }) async {
    if (files.isEmpty) {
      throw ArgumentError('Select at least one file to compress.');
    }
    if (format == ArchiveOutputFormat.gzip && files.length != 1) {
      throw ArgumentError('GZIP supports compressing a single file at a time.');
    }

    var totalInputSize = 0;
    for (final file in files) {
      totalInputSize += file.sizeBytes;
    }
    if (totalInputSize > maxArchiveInputBytes) {
      throw const ArchiveTooLargeException(
        'Selected files exceed the 120 MB offline archive limit.',
      );
    }

    final cleanBase = _sanitizeBaseName(archiveBaseName);
    final singleName = _sanitizeEntryName(files.first.displayName);
    final outputFileName =
        format == ArchiveOutputFormat.gzip
            ? '$singleName.gz'
            : '$cleanBase.${format.extension}';

    final bytes = await compute(_compressWorker, (
      paths: files.map((f) => f.path).toList(),
      names: files.map((f) => f.displayName).toList(),
      format: format,
      deflateLevel: level.deflateLevel,
      password:
          format == ArchiveOutputFormat.zip &&
                  password != null &&
                  password.isNotEmpty
              ? password
              : null,
    ));

    return CompressedArchiveResult(
      bytes: bytes,
      fileName: outputFileName,
      mimeType: format.mimeType,
      originalSizeBytes: totalInputSize,
      compressedSizeBytes: bytes.length,
      entryCount: files.length,
    );
  }

  /// Lists entries inside an archive without extracting files to disk.
  Future<ArchiveInspectionResult> inspectArchive({
    required String archivePath,
    required String archiveName,
    String? password,
  }) async {
    final file = File(archivePath);
    if (!await file.exists()) {
      throw const FileSystemException('Archive file does not exist.');
    }
    final archiveSize = await file.length();
    if (archiveSize > maxArchiveInputBytes) {
      throw const ArchiveTooLargeException(
        'Archive exceeds the 120 MB offline limit.',
      );
    }

    final result = await compute(_extractOrInspectWorker, (
      archivePath: archivePath,
      archiveName: archiveName,
      outputDirPath: null,
      password: password,
    ));
    return ArchiveInspectionResult(
      archiveName: archiveName,
      archiveSizeBytes: archiveSize,
      totalUncompressedBytes: result.totalUncompressedBytes,
      entries:
          result.entries
              .map(
                (e) => ArchiveEntryInfo(
                  relativePath: e.relativePath,
                  displayName: e.displayName,
                  sizeBytes: e.sizeBytes,
                  mimeType: FilePreviewReader.mimeTypeForName(e.displayName),
                ),
              )
              .toList(),
    );
  }

  /// Extracts an archive to a fresh folder inside the app temporary directory.
  Future<ArchiveInspectionResult> extractArchive({
    required String archivePath,
    required String archiveName,
    String? password,
    String? targetDirectoryPath,
  }) async {
    final file = File(archivePath);
    if (!await file.exists()) {
      throw const FileSystemException('Archive file does not exist.');
    }
    final archiveSize = await file.length();
    if (archiveSize > maxArchiveInputBytes) {
      throw const ArchiveTooLargeException(
        'Archive exceeds the 120 MB offline limit.',
      );
    }

    final outputDirPath =
        targetDirectoryPath ??
        await _createExtractionDirectory(archiveName);

    final result = await compute(_extractOrInspectWorker, (
      archivePath: archivePath,
      archiveName: archiveName,
      outputDirPath: outputDirPath,
      password: password,
    ));

    return ArchiveInspectionResult(
      archiveName: archiveName,
      archiveSizeBytes: archiveSize,
      totalUncompressedBytes: result.totalUncompressedBytes,
      extractionDirectory: outputDirPath,
      entries:
          result.entries
              .map(
                (e) => ArchiveEntryInfo(
                  relativePath: e.relativePath,
                  displayName: e.displayName,
                  sizeBytes: e.sizeBytes,
                  mimeType: FilePreviewReader.mimeTypeForName(e.displayName),
                  extractedPath: e.extractedPath,
                ),
              )
              .toList(),
    );
  }

  Future<String> _createExtractionDirectory(String archiveName) async {
    final tempDir = await getTemporaryDirectory();
    final safeBase = _sanitizeBaseName(archiveName);
    final dir = Directory(
      '${tempDir.path}/docuoffline_extract_${DateTime.now().microsecondsSinceEpoch}_$safeBase',
    );
    await dir.create(recursive: true);
    return dir.path;
  }

  static String _sanitizeBaseName(String raw) {
    final stripped = raw
        .replaceAll(RegExp(r'\.(tar\.gz|tar\.bz2|zip|tar|tgz|tbz2|gz|bz2)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[^a-zA-Z0-9._ -]'), '_')
        .trim();
    return stripped.isEmpty ? 'archive' : stripped;
  }

  static String _sanitizeEntryName(String raw) {
    final base = raw.split(RegExp(r'[/\\]')).last.trim();
    final cleaned = base.replaceAll(RegExp(r'[\x00-\x1F]'), '_');
    return cleaned.isEmpty ? 'file' : cleaned;
  }
}

typedef _CompressRequest =
    ({
      List<String> paths,
      List<String> names,
      ArchiveOutputFormat format,
      int deflateLevel,
      String? password,
    });

Uint8List _compressWorker(_CompressRequest request) {
  if (request.format == ArchiveOutputFormat.gzip) {
    final bytes = File(request.paths.first).readAsBytesSync();
    return GZipEncoder().encodeBytes(bytes, level: request.deflateLevel);
  }

  final archive = Archive();
  final usedNames = <String>{};
  for (var i = 0; i < request.paths.length; i++) {
    final fileBytes = File(request.paths[i]).readAsBytesSync();
    final entryName = _uniqueEntryName(
      ArchiveService._sanitizeEntryName(request.names[i]),
      usedNames,
    );
    usedNames.add(entryName.toLowerCase());
    archive.addFile(ArchiveFile(entryName, fileBytes.length, fileBytes));
  }

  if (request.format == ArchiveOutputFormat.zip) {
    return ZipEncoder(password: request.password).encodeBytes(
      archive,
      level: request.deflateLevel,
    );
  }

  final tarBytes = TarEncoder().encodeBytes(archive);
  return GZipEncoder().encodeBytes(tarBytes, level: request.deflateLevel);
}

String _uniqueEntryName(String candidate, Set<String> usedLowercase) {
  if (!usedLowercase.contains(candidate.toLowerCase())) return candidate;
  final dot = candidate.lastIndexOf('.');
  final stem = dot > 0 ? candidate.substring(0, dot) : candidate;
  final ext = dot > 0 ? candidate.substring(dot) : '';
  var index = 1;
  while (true) {
    final next = '$stem ($index)$ext';
    if (!usedLowercase.contains(next.toLowerCase())) return next;
    index++;
  }
}

typedef _ExtractRequest =
    ({
      String archivePath,
      String archiveName,
      String? outputDirPath,
      String? password,
    });

typedef _RawExtractedEntry =
    ({
      String relativePath,
      String displayName,
      int sizeBytes,
      String? extractedPath,
    });

typedef _ExtractWorkerResult =
    ({int totalUncompressedBytes, List<_RawExtractedEntry> entries});

_ExtractWorkerResult _extractOrInspectWorker(_ExtractRequest request) {
  final rawBytes = File(request.archivePath).readAsBytesSync();
  final lowerName = request.archiveName.toLowerCase();

  // Single-file GZIP or BZIP2 (not .tar.gz / .tgz / .tar.bz2 / .tbz2)
  if ((lowerName.endsWith('.gz') && !lowerName.endsWith('.tar.gz')) ||
      (lowerName.endsWith('.bz2') && !lowerName.endsWith('.tar.bz2'))) {
    final decompressed =
        lowerName.endsWith('.gz')
            ? GZipDecoder().decodeBytes(rawBytes)
            : BZip2Decoder().decodeBytes(rawBytes);
    if (decompressed.length > ArchiveService.maxTotalExtractedBytes) {
      throw const ArchiveTooLargeException(
        'Decompressed file exceeds the 250 MB safety limit.',
      );
    }
    final strippedName = _singleCompressedOutputName(request.archiveName);
    String? writtenPath;
    if (request.outputDirPath != null) {
      writtenPath = '${request.outputDirPath}/$strippedName';
      File(writtenPath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(decompressed, flush: true);
    }
    return (
      totalUncompressedBytes: decompressed.length,
      entries: [
        (
          relativePath: strippedName,
          displayName: strippedName,
          sizeBytes: decompressed.length,
          extractedPath: writtenPath,
        ),
      ],
    );
  }

  final Archive archive;
  var zipIsEncrypted = false;
  if (lowerName.endsWith('.zip')) {
    try {
      final decoder = ZipDecoder();
      archive = decoder.decodeBytes(
        rawBytes,
        password: request.password,
      );
      zipIsEncrypted = decoder.directory.fileHeaders.any(
        (header) => ((header.file?.flags ?? 0) & 0x1) != 0,
      );
      if (zipIsEncrypted &&
          (request.password == null || request.password!.isEmpty)) {
        throw const ArchivePasswordRequiredException(false);
      }
    } on ArchivePasswordRequiredException {
      rethrow;
    } catch (error) {
      final msg = error.toString().toLowerCase();
      if (msg.contains('password') || msg.contains('encrypted')) {
        throw ArchivePasswordRequiredException(request.password != null);
      }
      rethrow;
    }
  } else if (lowerName.endsWith('.tar.gz') || lowerName.endsWith('.tgz')) {
    final tarBytes = GZipDecoder().decodeBytes(rawBytes);
    if (tarBytes.length > ArchiveService.maxTotalExtractedBytes) {
      throw const ArchiveTooLargeException(
        'Decompressed archive exceeds the 250 MB safety limit.',
      );
    }
    archive = TarDecoder().decodeBytes(tarBytes);
  } else if (lowerName.endsWith('.tar.bz2') || lowerName.endsWith('.tbz2')) {
    final tarBytes = BZip2Decoder().decodeBytes(rawBytes);
    if (tarBytes.length > ArchiveTooLargeExceptionLimit.maxBytes) {
      throw const ArchiveTooLargeException(
        'Decompressed archive exceeds the 250 MB safety limit.',
      );
    }
    archive = TarDecoder().decodeBytes(tarBytes);
  } else if (lowerName.endsWith('.tar')) {
    archive = TarDecoder().decodeBytes(rawBytes);
  } else {
    throw UnsupportedError('Unsupported archive format.');
  }

  final entries = <_RawExtractedEntry>[];
  var totalBytes = 0;

  for (final file in archive.files) {
    if (!file.isFile) continue;
    if (entries.length >= ArchiveService.maxEntryCount) {
      throw const ArchiveTooLargeException(
        'Archive contains more than 1000 files.',
      );
    }

    final safeRelative = _sanitizeRelativePath(file.name);
    if (safeRelative == null) continue;

    // For ZIP files, detect missing or incorrect passwords cleanly.
    late final Uint8List content;
    try {
      content = file.readBytes() ?? Uint8List(0);
    } catch (error) {
      final msg = error.toString().toLowerCase();
      if (zipIsEncrypted ||
          msg.contains('password') ||
          msg.contains('encrypt') ||
          msg.contains('macs don\'t match')) {
        throw ArchivePasswordRequiredException(
          request.password != null && request.password!.isNotEmpty,
        );
      }
      rethrow;
    }

    totalBytes += content.length;
    if (totalBytes > ArchiveService.maxTotalExtractedBytes) {
      throw const ArchiveTooLargeException(
        'Extracted contents exceed the 250 MB safety limit.',
      );
    }

    String? writtenPath;
    if (request.outputDirPath != null) {
      writtenPath = '${request.outputDirPath}/$safeRelative';
      final outFile = File(writtenPath);
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(content, flush: true);
    }

    final displayName = safeRelative.split('/').last;
    entries.add((
      relativePath: safeRelative,
      displayName: displayName,
      sizeBytes: content.length,
      extractedPath: writtenPath,
    ));
  }

  return (totalUncompressedBytes: totalBytes, entries: entries);
}

abstract final class ArchiveTooLargeExceptionLimit {
  static const maxBytes = ArchiveService.maxTotalExtractedBytes;
}

String _singleCompressedOutputName(String archiveName) {
  final base = ArchiveService._sanitizeEntryName(archiveName);
  final stripped = base.replaceAll(
    RegExp(r'\.(gz|bz2)$', caseSensitive: false),
    '',
  );
  return stripped.isEmpty ? 'extracted_file' : stripped;
}

/// Prevents Zip-Slip path traversal (`../`, leading `/`, Windows drive letters).
String? _sanitizeRelativePath(String rawPath) {
  final normalized = rawPath.replaceAll('\\', '/').trim();
  if (normalized.isEmpty) return null;
  final segments =
      normalized
          .split('/')
          .where((s) => s.isNotEmpty && s != '.' && !s.contains(':'))
          .toList();
  if (segments.isEmpty || segments.any((s) => s == '..')) {
    return null;
  }
  return segments
      .map((s) => s.replaceAll(RegExp(r'[\x00-\x1F]'), '_'))
      .join('/');
}
