import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'domain/converter.dart';

class SaveArtifactResult {
  const SaveArtifactResult({
    required this.cachePath,
    required this.uri,
    required this.sizeBytes,
    required this.savedByUser,
  });

  final String cachePath;
  final String? uri;
  final int sizeBytes;
  final bool savedByUser;
}

Future<String> cacheSourceFile({
  required String sourcePath,
  required String sourceName,
}) async {
  final directory = await getApplicationDocumentsDirectory();
  final sourceDirectory = Directory('${directory.path}/source_files');
  await sourceDirectory.create(recursive: true);
  final safeName = sourceName.replaceAll(RegExp(r'[/\\]'), '_');
  final destination = File(
    '${sourceDirectory.path}/${DateTime.now().microsecondsSinceEpoch}_$safeName',
  );
  await File(sourcePath).copy(destination.path);
  return destination.path;
}

Future<SaveArtifactResult> saveArtifact({
  required ConvertedArtifact artifact,
  required bool promptForDestination,
}) async {
  final documents = await getApplicationDocumentsDirectory();
  final cacheDirectory = Directory('${documents.path}/converted_files');
  await cacheDirectory.create(recursive: true);
  final safeName = artifact.fileName.replaceAll(RegExp(r'[/\\]'), '_');
  final cachedFile = File(
    '${cacheDirectory.path}/${DateTime.now().microsecondsSinceEpoch}_$safeName',
  );
  await cachedFile.writeAsBytes(artifact.bytes, flush: true);

  if (!promptForDestination) {
    return SaveArtifactResult(
      cachePath: cachedFile.path,
      uri: Uri.file(cachedFile.path).toString(),
      sizeBytes: artifact.bytes.length,
      savedByUser: false,
    );
  }

  final extension = artifact.fileName.split('.').last;
  final selectedLocation =
      Platform.isAndroid
          ? await const MethodChannel(
            'docuoffline/files',
          ).invokeMethod<String>('saveSafFile', {
            'fileName': artifact.fileName,
            'mimeType': artifact.mimeType,
            'bytes': artifact.bytes,
          })
          : await FilePicker.platform.saveFile(
            dialogTitle: 'Save ${artifact.fileName}',
            fileName: artifact.fileName,
            type: FileType.custom,
            allowedExtensions: [extension],
            bytes: Platform.isIOS ? artifact.bytes : null,
          );

  if (selectedLocation == null) {
    return SaveArtifactResult(
      cachePath: cachedFile.path,
      uri: Uri.file(cachedFile.path).toString(),
      sizeBytes: artifact.bytes.length,
      savedByUser: false,
    );
  }

  String? uri;
  if (selectedLocation.startsWith('content://')) {
    uri = selectedLocation;
  } else {
    final selectedFile = File(selectedLocation);
    final targetPath =
        selectedLocation.endsWith('.$extension')
            ? selectedLocation
            : '$selectedLocation.$extension';
    await File(targetPath).writeAsBytes(artifact.bytes, flush: true);
    uri =
        Platform.isAndroid
            ? Uri.file(targetPath).toString()
            : Uri.file(targetPath).toString();
    if (await selectedFile.exists() && selectedFile.path != targetPath) {
      await selectedFile.delete();
    }
  }

  return SaveArtifactResult(
    cachePath: cachedFile.path,
    uri: uri,
    sizeBytes: artifact.bytes.length,
    savedByUser: true,
  );
}

class FolderFileEntry {
  const FolderFileEntry({
    required this.sourcePath,
    required this.relativePath,
    required this.displayName,
    required this.mimeType,
  });

  final String sourcePath;
  final String relativePath;
  final String displayName;
  final String mimeType;
}

/// Prompts the user for a destination folder and copies all [entries] there.
/// Returns the number of files written, or `null` if cancelled.
Future<int?> saveFilesToUserFolder(List<FolderFileEntry> entries) async {
  if (entries.isEmpty) return 0;

  if (Platform.isAndroid) {
    return const MethodChannel('docuoffline/files').invokeMethod<int>(
      'saveSafFolder',
      {
        'files': entries
            .map(
              (entry) => {
                'path': entry.sourcePath,
                'name': entry.displayName,
                'mimeType': entry.mimeType,
              },
            )
            .toList(),
      },
    );
  }

  final directoryPath = await FilePicker.platform.getDirectoryPath(
    dialogTitle: 'Choose destination folder',
  );
  if (directoryPath == null) return null;

  var count = 0;
  for (final entry in entries) {
    final source = File(entry.sourcePath);
    if (!await source.exists()) continue;
    final safeRelative = entry.relativePath
        .split('/')
        .where((part) => part.isNotEmpty && part != '.' && part != '..')
        .join(Platform.pathSeparator);
    final destination = File(
      '$directoryPath${Platform.pathSeparator}'
      '${safeRelative.isEmpty ? entry.displayName : safeRelative}',
    );
    await destination.parent.create(recursive: true);
    await source.copy(destination.path);
    count++;
  }
  return count;
}
