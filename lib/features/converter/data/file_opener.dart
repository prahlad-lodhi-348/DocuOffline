import 'dart:io';

import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'history_item.dart';

enum FileOpenResult { opened, missing, noApp }

class FileOpener {
  static const _channel = MethodChannel('docuoffline/files');

  static Future<bool> exists(HistoryItem item) async {
    if (await File(item.cachePath).exists()) return true;
    final uri = item.uri;
    if (uri == null) return false;
    if (Platform.isAndroid && uri.startsWith('content://')) {
      return await _channel.invokeMethod<bool>('uriExists', {'uri': uri}) ??
          false;
    }
    return uri.startsWith('file://')
        ? File.fromUri(Uri.parse(uri)).exists()
        : File(uri).exists();
  }

  static Future<FileOpenResult> open(HistoryItem item) async {
    if (!await exists(item)) return FileOpenResult.missing;
    return openPath(item.cachePath, item.mimeType, uri: item.uri);
  }

  static Future<FileOpenResult> openPath(
    String path,
    String mimeType, {
    String? uri,
  }) async {
    if (!await File(path).exists() && (!Platform.isAndroid || uri == null)) {
      return FileOpenResult.missing;
    }
    if (Platform.isAndroid) {
      final result = await _channel.invokeMethod<String>('openFile', {
        'path': path,
        'uri': uri,
        'mimeType': mimeType,
      });
      return switch (result) {
        'opened' => FileOpenResult.opened,
        'missing' => FileOpenResult.missing,
        _ => FileOpenResult.noApp,
      };
    }

    final result = await OpenFilex.open(path, type: mimeType);
    return result.type == ResultType.done
        ? FileOpenResult.opened
        : FileOpenResult.noApp;
  }

  static Future<void> share(HistoryItem item) async {
    if (!await exists(item)) throw const FileSystemException('missing');
    await sharePath(
      item.cachePath,
      item.displayName,
      item.mimeType,
      uri: item.uri,
    );
  }

  static Future<void> sharePath(
    String path,
    String displayName,
    String mimeType, {
    String? uri,
  }) async {
    if (!await File(path).exists() && (!Platform.isAndroid || uri == null)) {
      throw const FileSystemException('missing');
    }
    if (Platform.isAndroid) {
      final shared = await _channel.invokeMethod<bool>('shareFile', {
        'path': path,
        'uri': uri,
        'mimeType': mimeType,
      });
      if (shared != true) throw const FileSystemException('missing');
      return;
    }
    await Share.shareXFiles([
      XFile(path, mimeType: mimeType),
    ], subject: displayName);
  }

  static Future<String> stageForExternalApp(
    String path,
    String displayName,
  ) async {
    final source = File(path);
    if (!await source.exists()) throw const FileSystemException('missing');
    final temporaryDirectory = await getTemporaryDirectory();
    final sharedDirectory = Directory(
      '${temporaryDirectory.path}/docuoffline_shared_files',
    );
    await sharedDirectory.create(recursive: true);
    final safeName = displayName.replaceAll(RegExp(r'[/\\]'), '_');
    final destination = File(
      '${sharedDirectory.path}/${DateTime.now().microsecondsSinceEpoch}_$safeName',
    );
    await source.copy(destination.path);
    return destination.path;
  }

  static Future<Uint8List> readBytes(HistoryItem item) async {
    final cachedFile = File(item.cachePath);
    if (await cachedFile.exists()) return cachedFile.readAsBytes();
    final uri = item.uri;
    if (Platform.isAndroid && uri != null && uri.startsWith('content://')) {
      final bytes = await _channel.invokeMethod<Uint8List>('readUri', {
        'uri': uri,
      });
      if (bytes != null) return bytes;
    }
    if (uri != null && uri.startsWith('file://')) {
      return File.fromUri(Uri.parse(uri)).readAsBytes();
    }
    throw const FileSystemException('missing');
  }

  static Future<String> previewPath(HistoryItem item) async {
    final cachedFile = File(item.cachePath);
    if (await cachedFile.exists()) return cachedFile.path;
    final bytes = await readBytes(item);
    final temporaryDirectory = await getTemporaryDirectory();
    final safeName = item.displayName.replaceAll(RegExp(r'[/\\]'), '_');
    final previewFile = File(
      '${temporaryDirectory.path}/docuoffline_preview_'
      '${item.createdAt.microsecondsSinceEpoch}_$safeName',
    );
    await previewFile.writeAsBytes(bytes, flush: true);
    return previewFile.path;
  }

  static Future<void> openWordSearch() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openWordSearch');
  }
}
