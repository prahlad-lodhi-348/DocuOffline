import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../compression/data/archive_service.dart';
import '../../compression/presentation/compress_tab.dart';
import '../converter_service.dart';
import '../data/file_opener.dart';
import '../data/file_preview_reader.dart';
import '../data/image_compression_service.dart';
import '../data/history_item.dart';
import '../data/history_repository.dart';
import '../docx_saver.dart';
import '../domain/converter.dart';
import 'file_preview_page.dart';
import '../../../l10n/generated/app_localizations.dart';

class HomePage extends StatefulWidget {
  const HomePage({required this.onLocaleChanged, super.key});

  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _converter = ConverterService();
  final _historyRepository = HistoryRepository();
  final _searchController = TextEditingController();
  final _extractRequest = ValueNotifier<({String path, String name})?>(null);
  final _inputFormats = const [
    ConversionFormat.pdf,
    ConversionFormat.image,
    ConversionFormat.docx,
    ConversionFormat.txt,
  ];
  final _outputFormats = const [
    ConversionFormat.docx,
    ConversionFormat.pdf,
    ConversionFormat.txt,
    ConversionFormat.jpg,
    ConversionFormat.png,
  ];

  List<HistoryItem> _history = [];
  ConversionFormat _from = ConversionFormat.pdf;
  ConversionFormat _to = ConversionFormat.docx;
  String? _selectedPath;
  String? _selectedName;
  int? _selectedSize;
  int? _selectedPages;
  HistoryItem? _latestResult;
  String _status = 'choose_formats';
  String? _errorMessage;
  String _searchQuery = '';
  bool _busy = false;
  bool _cancelRequested = false;
  int _tabIndex = 0;

  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _extractRequest.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final items = await _historyRepository.load();
      final checked = <HistoryItem>[];
      for (final item in items) {
        checked.add(item.copyWith(isMissing: !await FileOpener.exists(item)));
      }
      if (mounted) setState(() => _history = checked);
    } catch (error, stackTrace) {
      debugPrint('Could not load conversion history: $error\n$stackTrace');
      if (mounted) _showError(_strings.historyLoadError);
    }
  }

  Future<void> _selectFile() async {
    if (_busy) return;
    final extensions = switch (_from) {
      ConversionFormat.pdf => ['pdf'],
      ConversionFormat.image => ['jpg', 'jpeg', 'png', 'heic', 'heif'],
      ConversionFormat.docx => ['docx'],
      ConversionFormat.txt => ['txt'],
      ConversionFormat.jpg || ConversionFormat.png => const <String>[],
    };
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: extensions,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final path = file.path;
      if (path == null) {
        _showError(_strings.inputFileMissing);
        return;
      }

      int? pages;
      if (_from == ConversionFormat.pdf) {
        final document = await PdfDocument.openFile(path);
        pages = document.pages.length;
        await document.dispose();
      }
      if (!mounted) return;
      setState(() {
        _selectedPath = path;
        _selectedName = file.name;
        _selectedSize = file.size;
        _selectedPages = pages;
        _latestResult = null;
        _errorMessage = null;
      });
    } catch (error, stackTrace) {
      debugPrint('Could not select input file: $error\n$stackTrace');
      _showError(_strings.inputReadError);
    }
  }

  void _selectFrom(ConversionFormat format) {
    if (_busy) return;
    setState(() {
      _from = format;
      if (!_converter.canConvert(format, _to)) {
        _to = _outputFormats.firstWhere(
          (candidate) => _converter.canConvert(format, candidate),
        );
      }
      _selectedPath = null;
      _selectedName = null;
      _selectedSize = null;
      _selectedPages = null;
      _latestResult = null;
    });
  }

  void _swapFormats() {
    if (!_converter.canConvert(_to, _from)) return;
    setState(() {
      final previousFrom = _from;
      _from = _to;
      _to = previousFrom;
      _selectedPath = null;
      _selectedName = null;
      _selectedSize = null;
      _selectedPages = null;
    });
  }

  Future<void> _convert() async {
    final path = _selectedPath;
    final name = _selectedName;
    if (_busy || path == null || name == null) return;

    setState(() {
      _busy = true;
      _cancelRequested = false;
      _errorMessage = null;
      _status = 'preparing';
    });

    var conversionFinished = false;
    try {
      final result = await _converter.convert(
        ConversionInput(path: path, displayName: name, format: _from),
        _to,
        onStatus: (status) {
          if (mounted) setState(() => _status = status);
        },
        isCancelled: () => _cancelRequested,
      );
      conversionFinished = true;
      if (_cancelRequested) throw const ConversionCancelled();
      if (result.artifacts.isEmpty) {
        throw const FormatException('No readable text was found.');
      }
      final sourceCachePath = await cacheSourceFile(
        sourcePath: path,
        sourceName: name,
      );

      final createdItems = <HistoryItem>[];
      for (var i = 0; i < result.artifacts.length; i++) {
        if (_cancelRequested) throw const ConversionCancelled();
        final artifact = result.artifacts[i];
        if (mounted) {
          setState(() {
            _status =
                result.artifacts.length == 1
                    ? 'save_file|${artifact.fileName}'
                    : 'saving_image|${i + 1}|${result.artifacts.length}';
          });
        }
        final saved = await saveArtifact(
          artifact: artifact,
          promptForDestination: true,
        );
        createdItems.add(
          HistoryItem(
            uri: saved.uri,
            displayName: artifact.fileName,
            sourceName: name,
            mimeType: artifact.mimeType,
            createdAt: DateTime.now(),
            sizeBytes: saved.sizeBytes,
            savedByUser: saved.savedByUser,
            cachePath: saved.cachePath,
            sourceCachePath: sourceCachePath,
            fromFormat: _from,
            toFormat: _to,
            pageCount: result.pageCount,
            paragraphCount: result.paragraphCount,
          ),
        );
      }

      final updatedHistory = [...createdItems.reversed, ..._history];
      await _historyRepository.save(updatedHistory);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _history = updatedHistory;
        _latestResult = createdItems.first;
        _status =
            createdItems.any((item) => item.savedByUser)
                ? 'conversion_complete_saved'
                : 'conversion_complete_private';
      });
    } on ConversionCancelled {
      if (mounted) setState(() => _status = 'conversion_cancelled');
    } catch (error, stackTrace) {
      debugPrint('Conversion failed: $error\n$stackTrace');
      _showError(
        error is FormatException
            ? _strings.noReadableContent
            : conversionFinished
            ? _strings.saveResultFailed
            : _strings.conversionFailed,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _cancelConversion() {
    setState(() {
      _cancelRequested = true;
      _status = 'cancelling';
    });
  }

  Future<void> _openFile(HistoryItem item) async {
    try {
      if (!await FileOpener.exists(item)) {
        final updated = item.copyWith(isMissing: true);
        _replaceHistoryItem(updated);
        _showError(_strings.fileMissingAction);
        return;
      }
      final path = await FileOpener.previewPath(item);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder:
              (_) => FilePreviewPage(
                path: path,
                displayName: item.displayName,
                mimeType: item.mimeType,
                onShare: () => _shareFile(item),
                onOpenExternally: () => _openExternally(item),
                onCrop: _cropAction(path, item.displayName, item.mimeType),
                onCompress: _compressAction(
                  path,
                  item.displayName,
                  item.mimeType,
                ),
                onExtractArchive:
                    ArchiveService.isSupportedArchiveName(item.displayName)
                        ? () => _requestArchiveExtraction(path, item.displayName)
                        : null,
              ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Could not preview converted file: $error\n$stackTrace');
      if (mounted) _showError(_strings.previewError);
    }
  }

  Future<void> _openSelectedFile() async {
    final path = _selectedPath;
    final name = _selectedName;
    if (path == null || name == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder:
            (_) => FilePreviewPage(
              path: path,
              displayName: name,
              mimeType: _from.mimeType,
              onCrop: _cropAction(path, name, _from.mimeType),
              onCompress: _compressAction(path, name, _from.mimeType),
            ),
      ),
    );
  }

  Future<void> _selectAnyFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.any);
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final path = file.path;
      if (path == null || !await File(path).exists()) {
        _showError(_strings.inputReadError);
        return;
      }
      final mimeType = FilePreviewReader.mimeTypeForName(file.name);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder:
              (_) => FilePreviewPage(
                path: path,
                displayName: file.name,
                mimeType: mimeType,
                onShare: () => _shareAnyFile(path, file.name, mimeType),
                onOpenExternally:
                    () => _openAnyFileExternally(path, file.name, mimeType),
                onCrop: _cropAction(path, file.name, mimeType),
                onCompress: _compressAction(path, file.name, mimeType),
                onExtractArchive:
                    ArchiveService.isSupportedArchiveName(file.name)
                        ? () => _requestArchiveExtraction(path, file.name)
                        : null,
              ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Could not open selected file: $error\n$stackTrace');
      if (mounted) _showError(_strings.inputReadError);
    }
  }

  void _requestArchiveExtraction(String path, String name) {
    setState(() => _tabIndex = 1);
    _extractRequest.value = (path: path, name: name);
  }

  Future<void> _recordHistoryItem(HistoryItem item) async {
    final updatedHistory = [item, ..._history];
    await _historyRepository.save(updatedHistory);
    if (mounted) {
      setState(() => _history = updatedHistory);
    }
  }

  Future<void> _previewCompressedFile({
    required String path,
    required String displayName,
    required String mimeType,
    VoidCallback? onShare,
    VoidCallback? onOpenExternally,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder:
            (_) => FilePreviewPage(
              path: path,
              displayName: displayName,
              mimeType: mimeType,
              onShare: onShare,
              onOpenExternally: onOpenExternally,
              onCrop: _cropAction(path, displayName, mimeType),
              onCompress: _compressAction(path, displayName, mimeType),
              onExtractArchive:
                  ArchiveService.isSupportedArchiveName(displayName)
                      ? () => _requestArchiveExtraction(path, displayName)
                      : null,
            ),
      ),
    );
  }

  Future<void> _openAnyFileExternallyWithUri(
    String path,
    String name,
    String mimeType, {
    String? uri,
  }) async {
    try {
      final result = await FileOpener.openPath(path, mimeType, uri: uri);
      if (!mounted || result == FileOpenResult.opened) return;
      if (result == FileOpenResult.missing) {
        _showError(_strings.fileMissingAction);
        return;
      }
      await _openAnyFileExternally(path, name, mimeType);
    } catch (error, stackTrace) {
      debugPrint('Could not open file externally: $error\n$stackTrace');
      if (mounted) await _openAnyFileExternally(path, name, mimeType);
    }
  }

  VoidCallback? _cropAction(String path, String name, String mimeType) {
    if (!mimeType.startsWith('image/') ||
        (!Platform.isAndroid && !Platform.isIOS)) {
      return null;
    }
    return () => _cropImage(path, name);
  }

  VoidCallback? _compressAction(String path, String name, String mimeType) {
    final extension = name.split('.').last.toLowerCase();
    if (!mimeType.startsWith('image/') ||
        !{'jpg', 'jpeg', 'png'}.contains(extension)) {
      return null;
    }
    return () => _chooseCompression(path, name, mimeType);
  }

  Future<void> _cropImage(String path, String name) async {
    try {
      final outputPng = name.toLowerCase().endsWith('.png');
      final theme = Theme.of(context);
      final cropped = await ImageCropper().cropImage(
        sourcePath: path,
        compressFormat:
            outputPng ? ImageCompressFormat.png : ImageCompressFormat.jpg,
        compressQuality: 95,
        uiSettings: [
          if (Platform.isAndroid)
            AndroidUiSettings(
              toolbarTitle: _strings.cropImage,
              toolbarColor: theme.colorScheme.surface,
              toolbarWidgetColor: theme.colorScheme.onSurface,
              activeControlsWidgetColor: theme.colorScheme.primary,
              initAspectRatio: CropAspectRatioPreset.original,
              aspectRatioPresets: [
                CropAspectRatioPreset.original,
                CropAspectRatioPreset.square,
                CropAspectRatioPreset.ratio4x3,
                CropAspectRatioPreset.ratio16x9,
              ],
            ),
          if (Platform.isIOS)
            IOSUiSettings(
              title: _strings.cropImage,
              aspectRatioPresets: [
                CropAspectRatioPreset.original,
                CropAspectRatioPreset.square,
                CropAspectRatioPreset.ratio4x3,
                CropAspectRatioPreset.ratio16x9,
              ],
            ),
        ],
      );
      if (cropped == null || !mounted) return;
      final extension = outputPng ? 'png' : 'jpg';
      final bytes = await File(cropped.path).readAsBytes();
      await _saveEditedImage(
        bytes: bytes,
        fileName: _editedImageName(name, 'cropped', extension),
        mimeType: outputPng ? 'image/png' : 'image/jpeg',
      );
    } catch (error, stackTrace) {
      debugPrint('Could not crop image: $error\n$stackTrace');
      _showImageEditError();
    }
  }

  Future<void> _chooseCompression(
    String path,
    String name,
    String mimeType,
  ) async {
    final strings = _strings;
    final preset = await showModalBottomSheet<ImageCompressionPreset>(
      context: context,
      showDragHandle: true,
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Text(
                    strings.compressionPresets,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.compress_rounded),
                  title: Text(strings.smallFile),
                  subtitle: Text(strings.smallFileDescription),
                  onTap:
                      () => Navigator.pop(
                        context,
                        ImageCompressionPreset.smallFile,
                      ),
                ),
                ListTile(
                  leading: const Icon(Icons.balance_rounded),
                  title: Text(strings.balancedCompression),
                  subtitle: Text(strings.balancedCompressionDescription),
                  onTap:
                      () => Navigator.pop(
                        context,
                        ImageCompressionPreset.balanced,
                      ),
                ),
                ListTile(
                  leading: const Icon(Icons.high_quality_rounded),
                  title: Text(strings.highQualityCompression),
                  subtitle: Text(strings.highQualityCompressionDescription),
                  onTap:
                      () => Navigator.pop(
                        context,
                        ImageCompressionPreset.highQuality,
                      ),
                ),
                if (name.toLowerCase().endsWith('.png'))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: Text(
                      strings.pngCompressionNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
    );
    if (preset == null || !mounted) return;

    var progressDialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => PopScope(
            canPop: false,
            child: AlertDialog(
              content: Row(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: 20),
                  Expanded(child: Text(strings.compressingImage)),
                ],
              ),
            ),
          ),
    );
    try {
      final bytes = await ImageCompressionService().compressFile(path, preset);
      if (!mounted) return;
      Navigator.of(context).pop();
      progressDialogOpen = false;
      await _saveEditedImage(
        bytes: bytes,
        fileName: _editedImageName(name, 'compressed', _imageExtension(name)),
        mimeType: mimeType,
      );
    } catch (error, stackTrace) {
      debugPrint('Could not compress image: $error\n$stackTrace');
      if (mounted) {
        if (progressDialogOpen) Navigator.of(context).pop();
        _showImageEditError();
      }
    }
  }

  Future<void> _saveEditedImage({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    final saved = await saveArtifact(
      artifact: ConvertedArtifact(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
      ),
      promptForDestination: true,
    );
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder:
            (_) => FilePreviewPage(
              path: saved.cachePath,
              displayName: fileName,
              mimeType: mimeType,
              onShare: () => _shareAnyFile(saved.cachePath, fileName, mimeType),
              onOpenExternally:
                  () => _openAnyFileExternally(
                    saved.cachePath,
                    fileName,
                    mimeType,
                  ),
              onCrop: _cropAction(saved.cachePath, fileName, mimeType),
              onCompress: _compressAction(saved.cachePath, fileName, mimeType),
            ),
      ),
    );
  }

  String _editedImageName(String name, String suffix, String extension) {
    final lastDot = name.lastIndexOf('.');
    final baseName = lastDot > 0 ? name.substring(0, lastDot) : name;
    return '${baseName}_$suffix.$extension';
  }

  String _imageExtension(String name) {
    final extension = name.split('.').last.toLowerCase();
    return extension == 'jpeg' ? 'jpg' : extension;
  }

  void _showImageEditError() {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_strings.imageEditFailed)));
  }

  Future<void> _shareAnyFile(String path, String name, String mimeType) async {
    try {
      final stagedPath = await FileOpener.stageForExternalApp(path, name);
      await FileOpener.sharePath(stagedPath, name, mimeType);
    } catch (error, stackTrace) {
      debugPrint('Could not share selected file: $error\n$stackTrace');
      if (mounted) _showError(_strings.shareFailed);
    }
  }

  Future<void> _openAnyFileExternally(
    String path,
    String name,
    String mimeType,
  ) async {
    try {
      final stagedPath = await FileOpener.stageForExternalApp(path, name);
      final result = await FileOpener.openPath(stagedPath, mimeType);
      if (!mounted || result == FileOpenResult.opened) return;
      if (result == FileOpenResult.missing) {
        _showError(_strings.fileMissingAction);
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder:
            (context) => SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _strings.noAppFound,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(_strings.noAppDescription),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _shareAnyFile(path, name, mimeType);
                      },
                      icon: const Icon(Icons.share_rounded),
                      label: Text(_strings.shareWithAnotherApp),
                    ),
                  ],
                ),
              ),
            ),
      );
    } catch (error, stackTrace) {
      debugPrint('Could not open file in another app: $error\n$stackTrace');
      if (mounted) _showError(_strings.previewError);
    }
  }

  Future<void> _openExternally(HistoryItem item) async {
    try {
      final result = await FileOpener.open(item);
      if (!mounted || result == FileOpenResult.opened) return;
      if (result == FileOpenResult.missing) {
        _replaceHistoryItem(item.copyWith(isMissing: true));
        _showError(_strings.fileMissingAction);
        return;
      }
      await _showOpenFallback(item);
    } catch (error, stackTrace) {
      debugPrint('Could not open file in external app: $error\n$stackTrace');
      if (mounted) await _showOpenFallback(item);
    }
  }

  Future<void> _showOpenFallback(HistoryItem item) async {
    final strings = _strings;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder:
          (context) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.noAppFound,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.noAppDescription,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _shareFile(item);
                    },
                    icon: const Icon(Icons.share_rounded),
                    label: Text(strings.shareWithAnotherApp),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _saveCopy(item);
                    },
                    icon: const Icon(Icons.save_alt_rounded),
                    label: Text(strings.saveCopy),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      try {
                        await FileOpener.openWordSearch();
                      } catch (error, stackTrace) {
                        debugPrint(
                          'Could not open Play Store search: $error\n$stackTrace',
                        );
                        if (mounted) {
                          _showError(strings.playStoreFailed);
                        }
                      }
                    },
                    child: Text(strings.playStoreWordWps),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Future<void> _shareFile(HistoryItem item) async {
    try {
      await FileOpener.share(item);
    } catch (error, stackTrace) {
      debugPrint('Could not share converted file: $error\n$stackTrace');
      if (mounted) _showError(_strings.shareFailed);
    }
  }

  Future<void> _saveCopy(HistoryItem item) async {
    try {
      final bytes = await FileOpener.readBytes(item);
      await saveArtifact(
        artifact: ConvertedArtifact(
          bytes: bytes,
          fileName: item.displayName,
          mimeType: item.mimeType,
        ),
        promptForDestination: true,
      );
    } catch (error, stackTrace) {
      debugPrint('Could not save another copy: $error\n$stackTrace');
      if (mounted) _showError(_strings.copyFailed);
    }
  }

  Future<void> _rename(HistoryItem item) async {
    final controller = TextEditingController(text: item.displayName);
    final name = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(_strings.renameFile),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(labelText: _strings.fileName),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, controller.text.trim()),
                child: Text(_strings.rename),
              ),
            ],
          ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    final extension =
        item.displayName.contains('.')
            ? '.${item.displayName.split('.').last}'
            : '';
    final updatedName = name.endsWith(extension) ? name : '$name$extension';
    final oldFile = File(item.cachePath);
    final updatedPath =
        '${oldFile.parent.path}/${DateTime.now().microsecondsSinceEpoch}_$updatedName';
    try {
      await oldFile.rename(updatedPath);
    } catch (error, stackTrace) {
      debugPrint('Could not rename converted file: $error\n$stackTrace');
      if (mounted) _showError(_strings.renameFailed);
      return;
    }
    final updated = item.copyWith(
      displayName: updatedName,
      cachePath: updatedPath,
    );
    _replaceHistoryItem(updated, previousCachePath: item.cachePath);
    try {
      await _historyRepository.save(_history);
    } catch (error, stackTrace) {
      debugPrint('Could not save renamed history entry: $error\n$stackTrace');
      if (mounted) {
        _showError(_strings.renameHistoryFailed);
      }
    }
  }

  Future<void> _reconvert(HistoryItem item) async {
    if (!await File(item.sourceCachePath).exists()) {
      _showError(_strings.sourceMissing);
      return;
    }
    setState(() {
      _from = item.fromFormat;
      _to = item.toFormat;
      _selectedPath = item.sourceCachePath;
      _selectedName = item.sourceName;
      _selectedSize = File(item.sourceCachePath).lengthSync();
      _selectedPages = null;
      _tabIndex = 0;
    });
  }

  Future<void> _removeHistoryItem(HistoryItem item) async {
    final updated =
        _history.where((entry) => entry.cachePath != item.cachePath).toList();
    setState(() {
      _history = updated;
      if (_latestResult?.cachePath == item.cachePath) _latestResult = null;
    });
    try {
      await _historyRepository.save(updated);
      final output = File(item.cachePath);
      if (await output.exists()) await output.delete();
      final stillUsed = updated.any(
        (entry) => entry.sourceCachePath == item.sourceCachePath,
      );
      if (!stillUsed) {
        final source = File(item.sourceCachePath);
        if (await source.exists()) await source.delete();
      }
    } catch (error, stackTrace) {
      debugPrint('Could not remove history entry: $error\n$stackTrace');
      if (mounted) _showError(_strings.removeHistoryFailed);
    }
  }

  void _replaceHistoryItem(HistoryItem updated, {String? previousCachePath}) {
    final oldCachePath = previousCachePath ?? updated.cachePath;
    setState(() {
      _history =
          _history
              .map((entry) => entry.cachePath == oldCachePath ? updated : entry)
              .toList();
      if (_latestResult?.cachePath == oldCachePath) {
        _latestResult = updated;
      }
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  String _localizedStatus(String value, [AppLocalizations? strings]) {
    final l10n = strings ?? _strings;
    final parts = value.split('|');
    final page = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final total = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
    return switch (parts.first) {
      'choose_formats' => l10n.chooseFormats,
      'preparing' => l10n.preparing,
      'cancelling' => l10n.cancelling,
      'conversion_cancelled' => l10n.conversionCancelled,
      'conversion_complete_saved' => l10n.conversionCompleteSaved,
      'conversion_complete_private' => l10n.conversionCompletePrivate,
      'recognizing_image' => l10n.statusRecognizingImage,
      'opening_pdf' => l10n.statusOpeningPdf,
      'extracting_page' => l10n.statusExtractingPage(page, total),
      'ocr_page' => l10n.statusOcrPage(page, total),
      'render_page' => l10n.statusRenderingPage(page, total),
      'building_docx' => l10n.statusBuildingDocx,
      'building_pdf' => l10n.statusBuildingPdf,
      'save_file' => l10n.savingFile(parts.skip(1).join('|')),
      'saving_image' => l10n.savingImage(page, total),
      _ => value,
    };
  }

  String _localizeDigits(String value) {
    if (_strings.localeName != 'hi') return value;
    const digits = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    return value.replaceAllMapped(
      RegExp(r'\d'),
      (match) => digits[int.parse(match[0]!)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = _strings;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'DocuOffline',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          PopupMenuButton<Locale>(
            tooltip: strings.language,
            icon: const Icon(Icons.translate_rounded),
            onSelected: widget.onLocaleChanged,
            itemBuilder:
                (context) => [
                  PopupMenuItem(
                    value: const Locale('en'),
                    child: Text(strings.english),
                  ),
                  PopupMenuItem(
                    value: const Locale('hi'),
                    child: Text(strings.hindi),
                  ),
                ],
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: _OfflineBadge(),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _tabIndex,
          children: [
            _buildConvertPage(theme),
            CompressTab(
              onRecordHistory: _recordHistoryItem,
              onPreviewFile: _previewCompressedFile,
              onShareFile: _shareAnyFile,
              onOpenExternally: _openAnyFileExternallyWithUri,
              extractRequest: _extractRequest,
            ),
            _buildHistoryPage(theme),
            _buildOpenFilePage(theme),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.swap_horiz_rounded),
            label: strings.convertTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.folder_zip_rounded),
            label: strings.compressTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_rounded),
            label: strings.historyTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.folder_open_rounded),
            label: strings.openFilesTab,
          ),
        ],
      ),
    );
  }

  Widget _buildOpenFilePage(ThemeData theme) {
    final strings = _strings;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.folder_open_rounded,
                    size: 52,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    strings.openFilesTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.openFilesDescription,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _selectAnyFile,
                    icon: const Icon(Icons.file_open_rounded),
                    label: Text(strings.browseFiles),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConvertPage(ThemeData theme) {
    final strings = _strings;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.convertPrivately,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                strings.onDeviceOnly,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              _buildFormatSelector(theme),
              const SizedBox(height: 12),
              _buildSelectCard(theme),
              if (_selectedPath != null) ...[
                const SizedBox(height: 12),
                _buildFilePreview(theme),
              ],
              const SizedBox(height: 12),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: !_busy && _selectedPath != null ? _convert : null,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    _busy ? strings.convertingOffline : strings.convert,
                  ),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child:
                    _busy
                        ? _buildProgress(theme)
                        : _latestResult != null
                        ? _buildResultCard(theme, _latestResult!)
                        : _buildStatus(theme),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                _buildErrorCard(theme),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormatSelector(ThemeData theme) {
    final scheme = theme.colorScheme;
    final strings = _strings;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.convertFrom, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final format in _inputFormats)
                  ChoiceChip(
                    label: Text(
                      format == ConversionFormat.image
                          ? strings.imageExtensions
                          : _formatLabel(format),
                    ),
                    selected: _from == format,
                    onSelected: _busy ? null : (_) => _selectFrom(format),
                    avatar: Icon(_formatIcon(format), size: 17),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Divider(color: scheme.outlineVariant)),
                IconButton(
                  tooltip: strings.swapFormats,
                  onPressed:
                      !_busy && _converter.canConvert(_to, _from)
                          ? _swapFormats
                          : null,
                  icon: const Icon(Icons.swap_vert_rounded),
                ),
                Expanded(child: Divider(color: scheme.outlineVariant)),
              ],
            ),
            Text(strings.convertTo, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final format in _outputFormats)
                  _outputFormatChip(theme, format),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              strings.unsupportedHint,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _outputFormatChip(ThemeData theme, ConversionFormat format) {
    final supported = _converter.canConvert(_from, format);
    final strings = _strings;
    return Tooltip(
      message: supported ? _formatLabel(format) : strings.notSupported,
      child: Semantics(
        enabled: supported,
        label:
            supported
                ? _formatLabel(format)
                : '${_formatLabel(format)}, ${strings.notSupported}',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ChoiceChip(
              avatar: Icon(_formatIcon(format), size: 17),
              label: Text(_formatLabel(format)),
              selected: _to == format,
              onSelected:
                  !_busy && supported
                      ? (_) => setState(() {
                        _to = format;
                        _latestResult = null;
                      })
                      : null,
            ),
            if (!supported)
              Text(
                strings.notSupported,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectCard(ThemeData theme) {
    final scheme = theme.colorScheme;
    final strings = _strings;
    return Semantics(
      button: true,
      label: strings.selectFileSemantics(_formatLabel(_from)),
      child: CustomPaint(
        painter: _DashedBorderPainter(color: scheme.outlineVariant, radius: 18),
        child: Material(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: _busy ? null : _selectFile,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              child: Column(
                children: [
                  Icon(
                    _selectedName == null
                        ? Icons.cloud_upload_outlined
                        : Icons.check_circle_outline_rounded,
                    size: 36,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _selectedName ?? strings.selectFile,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    strings.browseDevice,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    children: [
                      for (final label in _supportedExtensions)
                        Chip(
                          label: Text(label),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<String> get _supportedExtensions => switch (_from) {
    ConversionFormat.pdf => const ['PDF'],
    ConversionFormat.image => const ['JPG', 'PNG', 'HEIC'],
    ConversionFormat.docx => const ['DOCX'],
    ConversionFormat.txt => const ['TXT'],
    ConversionFormat.jpg || ConversionFormat.png => const [],
  };

  Widget _buildFilePreview(ThemeData theme) {
    final scheme = theme.colorScheme;
    final strings = _strings;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(_formatIcon(_from), color: scheme.primary, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    strings.pageSize(
                      _formatBytes(_selectedSize ?? 0),
                      _selectedPages == null
                          ? strings.pagesDetectedDuringConversion
                          : strings.pageCount(_selectedPages!),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: strings.preview,
              onPressed: _openSelectedFile,
              icon: const Icon(Icons.visibility_outlined),
            ),
            IconButton(
              tooltip: strings.removeSelectedFile,
              onPressed:
                  _busy
                      ? null
                      : () => setState(() {
                        _selectedPath = null;
                        _selectedName = null;
                        _selectedSize = null;
                        _selectedPages = null;
                      }),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgress(ThemeData theme) {
    final strings = _strings;
    return Card(
      key: const ValueKey('progress'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LinearProgressIndicator(minHeight: 5),
            const SizedBox(height: 12),
            Text(_localizedStatus(_status), style: theme.textTheme.bodyMedium),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _cancelConversion,
                icon: const Icon(Icons.close_rounded),
                label: Text(strings.cancel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(ThemeData theme, HistoryItem item) {
    final scheme = theme.colorScheme;
    final strings = _strings;
    return Card(
      key: ValueKey(item.cachePath),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.green),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              strings.conversionType(
                _formatLabel(item.fromFormat),
                _formatLabel(item.toFormat),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                _infoChip(strings.pageCount(item.pageCount)),
                _infoChip(strings.paragraphCount(item.paragraphCount)),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                FilledButton.icon(
                  onPressed: () => _openFile(item),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(strings.open),
                ),
                OutlinedButton.icon(
                  onPressed: () => _shareFile(item),
                  icon: const Icon(Icons.share_rounded),
                  label: Text(strings.share),
                ),
                TextButton.icon(
                  onPressed: () => _saveCopy(item),
                  icon: const Icon(Icons.save_alt_rounded),
                  label: Text(strings.saveCopy),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatus(ThemeData theme) {
    final strings = _strings;
    return Card(
      key: const ValueKey('status'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.lock_outline_rounded, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(_localizedStatus(_status, strings))),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(ThemeData theme) {
    final strings = _strings;
    return Dismissible(
      key: const ValueKey('conversion-error'),
      direction: DismissDirection.horizontal,
      onDismissed: (_) => setState(() => _errorMessage = null),
      child: Card(
        color: theme.colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: theme.colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
              if (_selectedPath != null && !_busy)
                TextButton(onPressed: _convert, child: Text(strings.retry)),
              IconButton(
                tooltip: strings.dismiss,
                onPressed: () => setState(() => _errorMessage = null),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryPage(ThemeData theme) {
    final strings = _strings;
    final query = _searchQuery.toLowerCase();
    final filtered =
        _history
            .where(
              (item) =>
                  item.displayName.toLowerCase().contains(query) ||
                  (item.customLabel?.toLowerCase().contains(query) ?? false) ||
                  '${_formatLabel(item.fromFormat)} ${_formatLabel(item.toFormat)}'
                      .toLowerCase()
                      .contains(query),
            )
            .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: strings.searchHistory,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon:
                  _searchQuery.isEmpty
                      ? null
                      : IconButton(
                        tooltip: strings.clearSearch,
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        Expanded(
          child:
              filtered.isEmpty
                  ? _history.isEmpty
                      ? _buildEmptyHistory(theme)
                      : Center(
                        child: Text(
                          strings.noMatchingFiles,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                  : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder:
                        (context, index) =>
                            _historyTile(theme, filtered[index]),
                  ),
        ),
      ],
    );
  }

  Widget _historyTile(ThemeData theme, HistoryItem item) {
    final scheme = theme.colorScheme;
    final strings = _strings;
    return Dismissible(
      key: ValueKey(item.cachePath),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: scheme.error,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete_outline_rounded, color: scheme.onError),
      ),
      onDismissed: (_) => _removeHistoryItem(item),
      child: Card(
        child: ListTile(
          minVerticalPadding: 12,
          leading: CircleAvatar(
            backgroundColor:
                item.customLabel != null
                    ? scheme.secondary
                    : _formatColor(item.toFormat, scheme),
            child: Icon(
              item.customLabel != null &&
                      item.displayName.toLowerCase().endsWith('.zip')
                  ? Icons.folder_zip_rounded
                  : _formatIcon(item.toFormat),
              color: Colors.white,
            ),
          ),
          title: Text(
            item.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.customLabel ??
                    strings.conversionType(
                      _formatLabel(item.fromFormat),
                      _formatLabel(item.toFormat),
                    ),
              ),
              Text(
                '${_formatDate(item.createdAt)} · ${_formatBytes(item.sizeBytes)}',
              ),
              if (item.isMissing)
                Text(
                  strings.fileMissing,
                  style: TextStyle(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          trailing: PopupMenuButton<String>(
            tooltip: strings.fileActions,
            onSelected: (action) => _handleHistoryAction(action, item),
            itemBuilder:
                (context) => [
                  if (!item.isMissing)
                    PopupMenuItem(value: 'share', child: Text(strings.share)),
                  if (!item.isMissing)
                    PopupMenuItem(value: 'rename', child: Text(strings.rename)),
                  if (item.isMissing)
                    PopupMenuItem(
                      value: 'reconvert',
                      child: Text(strings.reconvert),
                    ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(strings.removeFromHistory),
                  ),
                ],
            icon: const Icon(Icons.more_vert_rounded),
          ),
          onTap: item.isMissing ? null : () => _openFile(item),
          onLongPress: () => _showHistoryActions(item),
        ),
      ),
    );
  }

  Future<void> _handleHistoryAction(String action, HistoryItem item) async {
    switch (action) {
      case 'share':
        await _shareFile(item);
      case 'rename':
        await _rename(item);
      case 'reconvert':
        await _reconvert(item);
      case 'delete':
        await _removeHistoryItem(item);
    }
  }

  Future<void> _showHistoryActions(HistoryItem item) async {
    final strings = _strings;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder:
          (context) => SafeArea(
            child: Wrap(
              children: [
                if (!item.isMissing)
                  ListTile(
                    leading: const Icon(Icons.share_rounded),
                    title: Text(strings.share),
                    onTap: () {
                      Navigator.pop(context);
                      _shareFile(item);
                    },
                  ),
                if (!item.isMissing)
                  ListTile(
                    leading: const Icon(Icons.edit_rounded),
                    title: Text(strings.rename),
                    onTap: () {
                      Navigator.pop(context);
                      _rename(item);
                    },
                  ),
                if (item.isMissing)
                  ListTile(
                    leading: const Icon(Icons.refresh_rounded),
                    title: Text(strings.reconvert),
                    onTap: () {
                      Navigator.pop(context);
                      _reconvert(item);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: Text(strings.removeFromHistory),
                  onTap: () {
                    Navigator.pop(context);
                    _removeHistoryItem(item);
                  },
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildEmptyHistory(ThemeData theme) {
    final strings = _strings;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_open_rounded,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.65),
            ),
            const SizedBox(height: 16),
            Text(
              strings.noConversions,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              strings.historyEmptyMessage,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(String label) => Chip(
    label: Text(label),
    visualDensity: VisualDensity.compact,
    padding: EdgeInsets.zero,
  );

  IconData _formatIcon(ConversionFormat format) => switch (format) {
    ConversionFormat.pdf => Icons.picture_as_pdf_rounded,
    ConversionFormat.image ||
    ConversionFormat.jpg ||
    ConversionFormat.png => Icons.image_rounded,
    ConversionFormat.docx => Icons.description_rounded,
    ConversionFormat.txt => Icons.article_rounded,
  };

  String _formatLabel(ConversionFormat format) => switch (format) {
    ConversionFormat.pdf => 'PDF',
    ConversionFormat.image => _strings.image,
    ConversionFormat.docx => 'DOCX',
    ConversionFormat.txt => 'TXT',
    ConversionFormat.jpg => 'JPG',
    ConversionFormat.png => 'PNG',
  };

  Color _formatColor(ConversionFormat format, ColorScheme scheme) =>
      switch (format) {
        ConversionFormat.pdf => const Color(0xFFCE4545),
        ConversionFormat.docx => const Color(0xFF3168C7),
        ConversionFormat.txt => const Color(0xFF41815B),
        _ => scheme.primary,
      };

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '${_localizeDigits('$bytes')} B';
    if (bytes < 1024 * 1024) {
      return '${_localizeDigits((bytes / 1024).toStringAsFixed(1))} KB';
    }
    return '${_localizeDigits((bytes / (1024 * 1024)).toStringAsFixed(1))} MB';
  }

  String _formatDate(DateTime date) => _localizeDigits(
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}',
  );
}

class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strings = AppLocalizations.of(context);
    return Semantics(
      label: strings.offlineSemantic,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_outlined, size: 15, color: scheme.tertiary),
            const SizedBox(width: 5),
            Text(
              strings.offlineBadge,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.tertiary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
    final path =
        Path()..addRRect(
          RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
        );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = mathMin(distance + 8, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 5;
      }
    }
  }

  double mathMin(double a, double b) => a < b ? a : b;

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}
