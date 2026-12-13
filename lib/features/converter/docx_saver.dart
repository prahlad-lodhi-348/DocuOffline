import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

class SaveDocxResult {
  const SaveDocxResult({
    required this.savedByUser,
    required this.openablePath,
    this.chosenLocation,
  });

  final bool savedByUser;
  final String openablePath;
  final String? chosenLocation;
}

/// Saves `.docx` bytes to an app-internal copy and prompts the user to pick
/// a destination using the platform file saver.
Future<SaveDocxResult> saveDocxBytes({
  required Uint8List bytes,
  required String defaultFileName,
}) async {
  final docsDir = await getApplicationDocumentsDirectory();
  final internalCopy = File('${docsDir.path}/$defaultFileName');
  await internalCopy.writeAsBytes(bytes, flush: true);

  final isMobile = Platform.isAndroid || Platform.isIOS;
  final savedPath = await FilePicker.platform.saveFile(
    dialogTitle: 'Save Word document',
    fileName: defaultFileName,
    type: isMobile ? FileType.any : FileType.custom,
    allowedExtensions: isMobile ? null : ['docx'],
    // file_picker 8.x requires bytes on Android/iOS and forbids bytes on desktop.
    bytes: isMobile ? bytes : null,
  );

  if (savedPath == null) {
    return SaveDocxResult(
      savedByUser: false,
      openablePath: internalCopy.path,
    );
  }

  if (!isMobile) {
    final outPath = savedPath.toLowerCase().endsWith('.docx')
        ? savedPath
        : '$savedPath.docx';
    await File(outPath).writeAsBytes(bytes, flush: true);
    return SaveDocxResult(
      savedByUser: true,
      openablePath: outPath,
      chosenLocation: outPath,
    );
  }

  return SaveDocxResult(
    savedByUser: true,
    openablePath:
        savedPath.startsWith('content://') ? internalCopy.path : savedPath,
    chosenLocation: savedPath,
  );
}
