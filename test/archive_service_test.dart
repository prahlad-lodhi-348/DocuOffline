import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:docuoffline/features/compression/data/archive_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;
  late ArchiveService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('docuoffline_archive_');
    service = ArchiveService();
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  test('compresses and extracts ZIP with duplicate name handling', () async {
    final dirA = await Directory('${tempDir.path}/a').create();
    final dirB = await Directory('${tempDir.path}/b').create();
    final file1 = File('${dirA.path}/notes.txt')..writeAsStringSync('Alpha');
    final file2 = File('${dirB.path}/notes.txt')..writeAsStringSync('Beta');

    final compressed = await service.compressFiles(
      files: [
        ArchiveInputFile(
          path: file1.path,
          displayName: 'notes.txt',
          sizeBytes: await file1.length(),
        ),
        ArchiveInputFile(
          path: file2.path,
          displayName: 'notes.txt',
          sizeBytes: await file2.length(),
        ),
      ],
      format: ArchiveOutputFormat.zip,
      level: ArchiveCompressionLevel.maximum,
      archiveBaseName: 'bundle',
    );

    expect(compressed.fileName, 'bundle.zip');
    expect(compressed.entryCount, 2);

    final zipFile = File('${tempDir.path}/bundle.zip')
      ..writeAsBytesSync(compressed.bytes);
    final extractedDir = Directory('${tempDir.path}/out_zip');
    final extracted = await service.extractArchive(
      archivePath: zipFile.path,
      archiveName: 'bundle.zip',
      targetDirectoryPath: extractedDir.path,
    );

    expect(extracted.entries.length, 2);
    expect(
      extracted.entries.map((e) => e.displayName).toSet(),
      {'notes.txt', 'notes (1).txt'},
    );
    expect(
      File(extracted.entries[0].extractedPath!).readAsStringSync(),
      'Alpha',
    );
    expect(
      File(extracted.entries[1].extractedPath!).readAsStringSync(),
      'Beta',
    );
  });

  test('compresses and extracts TAR.GZ and single-file GZIP', () async {
    final sample = File('${tempDir.path}/report.txt')
      ..writeAsStringSync('Offline report contents ' * 20);

    final tarGz = await service.compressFiles(
      files: [
        ArchiveInputFile(
          path: sample.path,
          displayName: 'report.txt',
          sizeBytes: await sample.length(),
        ),
      ],
      format: ArchiveOutputFormat.tarGz,
      level: ArchiveCompressionLevel.balanced,
      archiveBaseName: 'docs',
    );
    expect(tarGz.fileName, 'docs.tar.gz');
    final tarGzFile = File('${tempDir.path}/docs.tar.gz')
      ..writeAsBytesSync(tarGz.bytes);
    final outTar = Directory('${tempDir.path}/out_tar');
    final extractedTar = await service.extractArchive(
      archivePath: tarGzFile.path,
      archiveName: 'docs.tar.gz',
      targetDirectoryPath: outTar.path,
    );
    expect(extractedTar.entries.single.displayName, 'report.txt');
    expect(
      File(extractedTar.entries.single.extractedPath!).readAsStringSync(),
      'Offline report contents ' * 20,
    );

    final gzip = await service.compressFiles(
      files: [
        ArchiveInputFile(
          path: sample.path,
          displayName: 'report.txt',
          sizeBytes: await sample.length(),
        ),
      ],
      format: ArchiveOutputFormat.gzip,
      level: ArchiveCompressionLevel.maximum,
      archiveBaseName: 'ignored',
    );
    expect(gzip.fileName, 'report.txt.gz');
    expect(gzip.compressedSizeBytes, lessThan(gzip.originalSizeBytes));

    final gzFile = File('${tempDir.path}/report.txt.gz')
      ..writeAsBytesSync(gzip.bytes);
    final outGz = Directory('${tempDir.path}/out_gz');
    final extractedGz = await service.extractArchive(
      archivePath: gzFile.path,
      archiveName: 'report.txt.gz',
      targetDirectoryPath: outGz.path,
    );
    expect(extractedGz.entries.single.displayName, 'report.txt');
    expect(
      File(extractedGz.entries.single.extractedPath!).readAsStringSync(),
      'Offline report contents ' * 20,
    );
  });

  test('handles password-protected ZIP archives safely', () async {
    final secret = File('${tempDir.path}/secret.txt')
      ..writeAsStringSync('Confidential');
    final compressed = await service.compressFiles(
      files: [
        ArchiveInputFile(
          path: secret.path,
          displayName: 'secret.txt',
          sizeBytes: await secret.length(),
        ),
      ],
      format: ArchiveOutputFormat.zip,
      level: ArchiveCompressionLevel.balanced,
      archiveBaseName: 'locked',
      password: 'pass123',
    );

    final lockedFile = File('${tempDir.path}/locked.zip')
      ..writeAsBytesSync(compressed.bytes);
    final outDir = Directory('${tempDir.path}/out_locked');

    await expectLater(
      service.extractArchive(
        archivePath: lockedFile.path,
        archiveName: 'locked.zip',
        targetDirectoryPath: outDir.path,
      ),
      throwsA(
        isA<ArchivePasswordRequiredException>().having(
          (e) => e.invalidPassword,
          'invalidPassword',
          isFalse,
        ),
      ),
    );

    await expectLater(
      service.extractArchive(
        archivePath: lockedFile.path,
        archiveName: 'locked.zip',
        password: 'wrong',
        targetDirectoryPath: outDir.path,
      ),
      throwsA(
        isA<ArchivePasswordRequiredException>().having(
          (e) => e.invalidPassword,
          'invalidPassword',
          isTrue,
        ),
      ),
    );

    final unlocked = await service.extractArchive(
      archivePath: lockedFile.path,
      archiveName: 'locked.zip',
      password: 'pass123',
      targetDirectoryPath: outDir.path,
    );
    expect(
      File(unlocked.entries.single.extractedPath!).readAsStringSync(),
      'Confidential',
    );
  });

  test('ignores Zip-Slip traversal paths during extraction', () async {
    final archive = Archive()
      ..addFile(
        ArchiveFile(
          '../../outside.txt',
          4,
          utf8.encode('evil'),
        ),
      )
      ..addFile(
        ArchiveFile(
          'safe/good.txt',
          4,
          utf8.encode('good'),
        ),
      );
    final zipBytes = ZipEncoder().encodeBytes(archive);
    final maliciousZip = File('${tempDir.path}/malicious.zip')
      ..writeAsBytesSync(zipBytes);
    final nestedExtract = Directory('${tempDir.path}/nested/extract');

    final result = await service.extractArchive(
      archivePath: maliciousZip.path,
      archiveName: 'malicious.zip',
      targetDirectoryPath: nestedExtract.path,
    );

    expect(result.entries.length, 1);
    expect(result.entries.single.relativePath, 'safe/good.txt');
    expect(File('${tempDir.path}/outside.txt').existsSync(), isFalse);
  });
}
