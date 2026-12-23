import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../converter/converter_service.dart';
import '../../converter/data/history_item.dart';
import '../../converter/data/image_compression_service.dart';
import '../../converter/docx_saver.dart';
import '../../converter/domain/converter.dart';
import '../data/archive_service.dart';
import '../data/pdf_compression_service.dart';

enum _CompressTarget { archive, pdf, image }

class CompressTab extends StatefulWidget {
  const CompressTab({
    required this.onRecordHistory,
    required this.onPreviewFile,
    required this.onShareFile,
    required this.onOpenExternally,
    required this.extractRequest,
    super.key,
  });

  final Future<void> Function(HistoryItem item) onRecordHistory;
  final Future<void> Function({
    required String path,
    required String displayName,
    required String mimeType,
    VoidCallback? onShare,
    VoidCallback? onOpenExternally,
  })
  onPreviewFile;
  final Future<void> Function(String path, String displayName, String mimeType)
  onShareFile;
  final Future<void> Function(
    String path,
    String displayName,
    String mimeType, {
    String? uri,
  })
  onOpenExternally;
  final ValueNotifier<({String path, String name})?> extractRequest;

  @override
  State<CompressTab> createState() => _CompressTabState();
}

class _CompressTabState extends State<CompressTab> {
  final _archiveService = ArchiveService();
  final _pdfCompressionService = PdfCompressionService();
  final _imageCompressionService = ImageCompressionService();
  final _archiveNameController = TextEditingController(text: 'docuoffline_archive');
  final _passwordController = TextEditingController();

  bool _decompressMode = false;
  _CompressTarget _target = _CompressTarget.archive;

  // Archive compression state
  final List<ArchiveInputFile> _archiveInputs = [];
  ArchiveOutputFormat _archiveFormat = ArchiveOutputFormat.zip;
  ArchiveCompressionLevel _archiveLevel = ArchiveCompressionLevel.balanced;
  bool _protectZipWithPassword = false;

  // PDF compression state
  String? _pdfPath;
  String? _pdfName;
  int? _pdfSize;
  int? _pdfPages;
  PdfCompressionPreset _pdfPreset = PdfCompressionPreset.balanced;

  // Image compression state
  String? _imagePath;
  String? _imageName;
  int? _imageSize;
  ImageCompressionPreset _imagePreset = ImageCompressionPreset.balanced;

  // Shared compression progress & result state
  bool _busy = false;
  bool _cancelRequested = false;
  String _statusText = '';
  String? _errorMessage;
  ({
    String displayName,
    String cachePath,
    String? uri,
    String mimeType,
    int originalBytes,
    int compressedBytes,
    HistoryItem? historyItem,
  })?
  _compressedResult;

  // Decompression state
  ArchiveInspectionResult? _extractedArchive;

  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    widget.extractRequest.addListener(_handleExternalExtractRequest);
  }

  @override
  void dispose() {
    widget.extractRequest.removeListener(_handleExternalExtractRequest);
    _archiveNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleExternalExtractRequest() {
    final request = widget.extractRequest.value;
    if (request == null || _busy) return;
    widget.extractRequest.value = null;
    setState(() {
      _decompressMode = true;
      _errorMessage = null;
    });
    _extractArchiveAt(request.path, request.name);
  }

  Future<void> _pickArchiveInputFiles() async {
    if (_busy) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: true,
      );
      if (result == null || result.files.isEmpty) return;

      final added = <ArchiveInputFile>[];
      for (final file in result.files) {
        final path = file.path;
        if (path == null) continue;
        final size = file.size > 0 ? file.size : await File(path).length();
        added.add(
          ArchiveInputFile(
            path: path,
            displayName: file.name,
            sizeBytes: size,
          ),
        );
      }
      if (added.isEmpty || !mounted) return;
      setState(() {
        _archiveInputs.addAll(added);
        _compressedResult = null;
        _errorMessage = null;
        if (_archiveInputs.length > 1 &&
            _archiveFormat == ArchiveOutputFormat.gzip) {
          _archiveFormat = ArchiveOutputFormat.zip;
        }
      });
    } catch (error, stackTrace) {
      debugPrint('Could not pick files for compression: $error\n$stackTrace');
      _showError(_strings.inputReadError);
    }
  }

  Future<void> _pickPdfForCompression() async {
    if (_busy) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final path = file.path;
      if (path == null) {
        _showError(_strings.inputFileMissing);
        return;
      }
      final doc = await PdfDocument.openFile(path);
      final pages = doc.pages.length;
      await doc.dispose();
      final size = file.size > 0 ? file.size : await File(path).length();
      if (!mounted) return;
      setState(() {
        _pdfPath = path;
        _pdfName = file.name;
        _pdfSize = size;
        _pdfPages = pages;
        _compressedResult = null;
        _errorMessage = null;
      });
    } catch (error, stackTrace) {
      debugPrint('Could not pick PDF for compression: $error\n$stackTrace');
      _showError(_strings.inputReadError);
    }
  }

  Future<void> _pickImageForCompression() async {
    if (_busy) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final path = file.path;
      if (path == null) {
        _showError(_strings.inputFileMissing);
        return;
      }
      final size = file.size > 0 ? file.size : await File(path).length();
      if (!mounted) return;
      setState(() {
        _imagePath = path;
        _imageName = file.name;
        _imageSize = size;
        _compressedResult = null;
        _errorMessage = null;
      });
    } catch (error, stackTrace) {
      debugPrint('Could not pick image for compression: $error\n$stackTrace');
      _showError(_strings.inputReadError);
    }
  }

  Future<void> _runCompression() async {
    if (_busy) return;
    switch (_target) {
      case _CompressTarget.archive:
        await _runArchiveCompression();
      case _CompressTarget.pdf:
        await _runPdfCompression();
      case _CompressTarget.image:
        await _runImageCompression();
    }
  }

  Future<void> _runArchiveCompression() async {
    if (_archiveInputs.isEmpty) return;
    if (_archiveFormat == ArchiveOutputFormat.gzip &&
        _archiveInputs.length != 1) {
      _showError(_strings.gzipSingleFileHint);
      return;
    }

    setState(() {
      _busy = true;
      _cancelRequested = false;
      _errorMessage = null;
      _compressedResult = null;
      _statusText = _strings.compressingFiles;
    });

    try {
      final result = await _archiveService.compressFiles(
        files: _archiveInputs,
        format: _archiveFormat,
        level: _archiveLevel,
        archiveBaseName: _archiveNameController.text,
        password:
            _protectZipWithPassword ? _passwordController.text.trim() : null,
      );
      if (!mounted) return;
      setState(() => _statusText = _strings.savingFile(result.fileName));

      final saved = await saveArtifact(
        artifact: ConvertedArtifact(
          bytes: result.bytes,
          fileName: result.fileName,
          mimeType: result.mimeType,
        ),
        promptForDestination: true,
      );
      final sourceCache = await cacheSourceFile(
        sourcePath: _archiveInputs.first.path,
        sourceName: _archiveInputs.first.displayName,
      );
      final historyItem = HistoryItem(
        uri: saved.uri,
        displayName: result.fileName,
        sourceName:
            _archiveInputs.length == 1
                ? _archiveInputs.first.displayName
                : '${_archiveInputs.length} files',
        mimeType: result.mimeType,
        createdAt: DateTime.now(),
        sizeBytes: saved.sizeBytes,
        savedByUser: saved.savedByUser,
        cachePath: saved.cachePath,
        sourceCachePath: sourceCache,
        fromFormat: ConversionFormat.txt,
        toFormat: ConversionFormat.txt,
        pageCount: result.entryCount,
        paragraphCount: 0,
        customLabel: 'Compress → ${_archiveFormat.label}',
      );
      await widget.onRecordHistory(historyItem);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _compressedResult = (
          displayName: result.fileName,
          cachePath: saved.cachePath,
          uri: saved.uri,
          mimeType: result.mimeType,
          originalBytes: result.originalSizeBytes,
          compressedBytes: result.compressedSizeBytes,
          historyItem: historyItem,
        );
      });
    } on ArchiveTooLargeException catch (error) {
      _showError(error.message);
    } catch (error, stackTrace) {
      debugPrint('Archive compression failed: $error\n$stackTrace');
      _showError(_strings.compressFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runPdfCompression() async {
    final path = _pdfPath;
    final name = _pdfName;
    if (path == null || name == null) return;

    setState(() {
      _busy = true;
      _cancelRequested = false;
      _errorMessage = null;
      _compressedResult = null;
      _statusText = _strings.compressingPdf;
    });

    try {
      final result = await _pdfCompressionService.compressPdf(
        pdfPath: path,
        displayName: name,
        preset: _pdfPreset,
        onStatus: (status) {
          if (mounted) setState(() => _statusText = _localizedPdfStatus(status));
        },
        isCancelled: () => _cancelRequested,
      );
      if (_cancelRequested) throw const ConversionCancelled();
      if (!mounted) return;
      setState(() => _statusText = _strings.savingFile(result.fileName));

      final saved = await saveArtifact(
        artifact: ConvertedArtifact(
          bytes: result.bytes,
          fileName: result.fileName,
          mimeType: ConversionFormat.pdf.mimeType,
        ),
        promptForDestination: true,
      );
      final sourceCache = await cacheSourceFile(
        sourcePath: path,
        sourceName: name,
      );
      final historyItem = HistoryItem(
        uri: saved.uri,
        displayName: result.fileName,
        sourceName: name,
        mimeType: ConversionFormat.pdf.mimeType,
        createdAt: DateTime.now(),
        sizeBytes: saved.sizeBytes,
        savedByUser: saved.savedByUser,
        cachePath: saved.cachePath,
        sourceCachePath: sourceCache,
        fromFormat: ConversionFormat.pdf,
        toFormat: ConversionFormat.pdf,
        pageCount: result.pageCount,
        paragraphCount: 0,
        customLabel: 'PDF → Compressed PDF',
      );
      await widget.onRecordHistory(historyItem);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _compressedResult = (
          displayName: result.fileName,
          cachePath: saved.cachePath,
          uri: saved.uri,
          mimeType: ConversionFormat.pdf.mimeType,
          originalBytes: result.originalSizeBytes,
          compressedBytes: result.compressedSizeBytes,
          historyItem: historyItem,
        );
      });
    } on ConversionCancelled {
      if (mounted) setState(() => _statusText = _strings.conversionCancelled);
    } catch (error, stackTrace) {
      debugPrint('PDF compression failed: $error\n$stackTrace');
      _showError(_strings.compressFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runImageCompression() async {
    final path = _imagePath;
    final name = _imageName;
    if (path == null || name == null) return;

    setState(() {
      _busy = true;
      _cancelRequested = false;
      _errorMessage = null;
      _compressedResult = null;
      _statusText = _strings.compressingImage;
    });

    try {
      final originalSize = _imageSize ?? await File(path).length();
      final bytes = await _imageCompressionService.compressFile(
        path,
        _imagePreset,
      );
      if (!mounted) return;

      final ext = name.split('.').last.toLowerCase() == 'png' ? 'png' : 'jpg';
      final dot = name.lastIndexOf('.');
      final stem = dot > 0 ? name.substring(0, dot) : name;
      final outName = '${stem}_compressed.$ext';
      final mimeType = ext == 'png' ? 'image/png' : 'image/jpeg';

      final saved = await saveArtifact(
        artifact: ConvertedArtifact(
          bytes: bytes,
          fileName: outName,
          mimeType: mimeType,
        ),
        promptForDestination: true,
      );
      final sourceCache = await cacheSourceFile(
        sourcePath: path,
        sourceName: name,
      );
      final historyItem = HistoryItem(
        uri: saved.uri,
        displayName: outName,
        sourceName: name,
        mimeType: mimeType,
        createdAt: DateTime.now(),
        sizeBytes: saved.sizeBytes,
        savedByUser: saved.savedByUser,
        cachePath: saved.cachePath,
        sourceCachePath: sourceCache,
        fromFormat: ConversionFormat.image,
        toFormat: ext == 'png' ? ConversionFormat.png : ConversionFormat.jpg,
        pageCount: 1,
        paragraphCount: 0,
        customLabel: 'Image → Compressed ${ext.toUpperCase()}',
      );
      await widget.onRecordHistory(historyItem);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _compressedResult = (
          displayName: outName,
          cachePath: saved.cachePath,
          uri: saved.uri,
          mimeType: mimeType,
          originalBytes: originalSize,
          compressedBytes: bytes.length,
          historyItem: historyItem,
        );
      });
    } catch (error, stackTrace) {
      debugPrint('Image compression failed: $error\n$stackTrace');
      _showError(_strings.compressFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickAndExtractArchive() async {
    if (_busy) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type:
            Platform.isAndroid
                ? FileType.any
                : FileType.custom,
        allowedExtensions:
            Platform.isAndroid ? null : ArchiveService.supportedArchiveExtensions,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final path = file.path;
      if (path == null) {
        _showError(_strings.inputFileMissing);
        return;
      }
      if (!ArchiveService.isSupportedArchiveName(file.name)) {
        _showError(_strings.extractFailed);
        return;
      }
      await _extractArchiveAt(path, file.name);
    } catch (error, stackTrace) {
      debugPrint('Could not pick archive: $error\n$stackTrace');
      _showError(_strings.inputReadError);
    }
  }

  Future<void> _extractArchiveAt(
    String path,
    String name, {
    String? password,
  }) async {
    setState(() {
      _busy = true;
      _errorMessage = null;
      _statusText = _strings.extractingArchive;
    });

    try {
      final extracted = await _archiveService.extractArchive(
        archivePath: path,
        archiveName: name,
        password: password,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _extractedArchive = extracted);
    } on ArchivePasswordRequiredException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      final entered = await _promptArchivePassword(
        wrongPassword: error.invalidPassword,
      );
      if (entered != null && mounted) {
        await _extractArchiveAt(path, name, password: entered);
      }
      return;
    } on ArchiveTooLargeException catch (error) {
      _showError(error.message);
    } catch (error, stackTrace) {
      debugPrint('Archive extraction failed: $error\n$stackTrace');
      _showError(_strings.extractFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _promptArchivePassword({required bool wrongPassword}) async {
    final controller = TextEditingController();
    final strings = _strings;
    final password = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(strings.enterZipPassword),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (wrongPassword) ...[
                  Text(
                    strings.incorrectZipPassword,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: controller,
                  obscureText: true,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: strings.archivePassword,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, controller.text),
                child: Text(strings.unlock),
              ),
            ],
          ),
    );
    controller.dispose();
    return password;
  }

  Future<void> _saveAllExtracted() async {
    final archive = _extractedArchive;
    if (archive == null || archive.entries.isEmpty) return;

    try {
      final folderEntries =
          archive.entries
              .where((e) => e.extractedPath != null)
              .map(
                (e) => FolderFileEntry(
                  sourcePath: e.extractedPath!,
                  relativePath: e.relativePath,
                  displayName: e.displayName,
                  mimeType: e.mimeType,
                ),
              )
              .toList();
      final count = await saveFilesToUserFolder(folderEntries);
      if (!mounted || count == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_strings.savedFilesToFolder(count))),
      );
    } catch (error, stackTrace) {
      debugPrint('Could not save extracted folder: $error\n$stackTrace');
      _showError(_strings.saveFolderFailed);
    }
  }

  Future<void> _saveSingleExtracted(ArchiveEntryInfo entry) async {
    final extractedPath = entry.extractedPath;
    if (extractedPath == null) return;
    try {
      final bytes = await File(extractedPath).readAsBytes();
      await saveArtifact(
        artifact: ConvertedArtifact(
          bytes: bytes,
          fileName: entry.displayName,
          mimeType: entry.mimeType,
        ),
        promptForDestination: true,
      );
    } catch (error, stackTrace) {
      debugPrint('Could not save extracted entry: $error\n$stackTrace');
      _showError(_strings.copyFailed);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  String _localizedPdfStatus(String raw) {
    final parts = raw.split('|');
    if (parts.first == 'compressing_pdf_page' && parts.length >= 3) {
      final page = int.tryParse(parts[1]) ?? 0;
      final total = int.tryParse(parts[2]) ?? 0;
      return _strings.statusCompressingPdfPage(page, total);
    }
    if (parts.first == 'opening_pdf') return _strings.statusOpeningPdf;
    if (parts.first == 'building_pdf') return _strings.statusBuildingPdf;
    return raw;
  }

  bool get _canRunCompression => switch (_target) {
    _CompressTarget.archive =>
      _archiveInputs.isNotEmpty &&
          (_archiveFormat != ArchiveOutputFormat.gzip ||
              _archiveInputs.length == 1),
    _CompressTarget.pdf => _pdfPath != null,
    _CompressTarget.image => _imagePath != null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                strings.compressTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                strings.compressSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.compress_rounded),
                    label: Text(strings.compressMode),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.unarchive_rounded),
                    label: Text(strings.decompressMode),
                  ),
                ],
                selected: {_decompressMode},
                onSelectionChanged:
                    _busy
                        ? null
                        : (selection) => setState(() {
                          _decompressMode = selection.first;
                          _errorMessage = null;
                        }),
              ),
              const SizedBox(height: 16),
              if (!_decompressMode) ...[
                _buildCompressSection(theme),
              ] else ...[
                _buildDecompressSection(theme),
              ],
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

  Widget _buildCompressSection(ThemeData theme) {
    final strings = _strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              avatar: const Icon(Icons.folder_zip_outlined, size: 18),
              label: Text(strings.compressTargetArchive),
              selected: _target == _CompressTarget.archive,
              onSelected:
                  _busy
                      ? null
                      : (_) => setState(() {
                        _target = _CompressTarget.archive;
                        _compressedResult = null;
                        _errorMessage = null;
                      }),
            ),
            ChoiceChip(
              avatar: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: Text(strings.compressTargetPdf),
              selected: _target == _CompressTarget.pdf,
              onSelected:
                  _busy
                      ? null
                      : (_) => setState(() {
                        _target = _CompressTarget.pdf;
                        _compressedResult = null;
                        _errorMessage = null;
                      }),
            ),
            ChoiceChip(
              avatar: const Icon(Icons.image_outlined, size: 18),
              label: Text(strings.compressTargetImage),
              selected: _target == _CompressTarget.image,
              onSelected:
                  _busy
                      ? null
                      : (_) => setState(() {
                        _target = _CompressTarget.image;
                        _compressedResult = null;
                        _errorMessage = null;
                      }),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_target == _CompressTarget.archive) _buildArchiveComposer(theme),
        if (_target == _CompressTarget.pdf) _buildPdfComposer(theme),
        if (_target == _CompressTarget.image) _buildImageComposer(theme),
        const SizedBox(height: 12),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            onPressed: !_busy && _canRunCompression ? _runCompression : null,
            icon: const Icon(Icons.compress_rounded),
            label: Text(
              _busy ? strings.compressingFiles : strings.compressNow,
            ),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        if (_busy) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LinearProgressIndicator(minHeight: 5),
                  const SizedBox(height: 12),
                  Text(_statusText, style: theme.textTheme.bodyMedium),
                  if (_target == _CompressTarget.pdf)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed:
                            () => setState(() => _cancelRequested = true),
                        icon: const Icon(Icons.close_rounded),
                        label: Text(strings.cancel),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ] else if (_compressedResult case final result?) ...[
          const SizedBox(height: 12),
          _buildCompressedResultCard(theme, result),
        ],
      ],
    );
  }

  Widget _buildArchiveComposer(ThemeData theme) {
    final strings = _strings;
    final totalBytes = _archiveInputs.fold<int>(
      0,
      (sum, item) => sum + item.sizeBytes,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PickerCard(
          icon: Icons.note_add_outlined,
          title: strings.addFiles,
          subtitle: strings.addFilesSubtitle,
          onTap: _busy ? null : _pickArchiveInputFiles,
        ),
        if (_archiveInputs.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${strings.selectedFilesCount(_archiveInputs.length)} · ${_formatBytes(totalBytes)}',
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      TextButton(
                        onPressed:
                            _busy
                                ? null
                                : () => setState(_archiveInputs.clear),
                        child: Text(strings.clearSearch),
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  for (var i = 0; i < _archiveInputs.length; i++)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.insert_drive_file_outlined),
                      title: Text(
                        _archiveInputs[i].displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(_formatBytes(_archiveInputs[i].sizeBytes)),
                      trailing: IconButton(
                        tooltip: strings.removeSelectedFile,
                        onPressed:
                            _busy
                                ? null
                                : () => setState(
                                  () => _archiveInputs.removeAt(i),
                                ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(strings.archiveFormat, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final format in ArchiveOutputFormat.values)
                      ChoiceChip(
                        label: Text(format.label),
                        selected: _archiveFormat == format,
                        onSelected:
                            _busy
                                ? null
                                : (_) => setState(() => _archiveFormat = format),
                      ),
                  ],
                ),
                if (_archiveFormat == ArchiveOutputFormat.gzip &&
                    _archiveInputs.length > 1) ...[
                  const SizedBox(height: 6),
                  Text(
                    strings.gzipSingleFileHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  strings.compressionLevel,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(strings.levelFast),
                      selected: _archiveLevel == ArchiveCompressionLevel.fast,
                      onSelected:
                          _busy
                              ? null
                              : (_) => setState(
                                () => _archiveLevel = ArchiveCompressionLevel.fast,
                              ),
                    ),
                    ChoiceChip(
                      label: Text(strings.levelBalanced),
                      selected:
                          _archiveLevel == ArchiveCompressionLevel.balanced,
                      onSelected:
                          _busy
                              ? null
                              : (_) => setState(
                                () =>
                                    _archiveLevel =
                                        ArchiveCompressionLevel.balanced,
                              ),
                    ),
                    ChoiceChip(
                      label: Text(strings.levelMaximum),
                      selected:
                          _archiveLevel == ArchiveCompressionLevel.maximum,
                      onSelected:
                          _busy
                              ? null
                              : (_) => setState(
                                () =>
                                    _archiveLevel =
                                        ArchiveCompressionLevel.maximum,
                              ),
                    ),
                  ],
                ),
                if (_archiveFormat != ArchiveOutputFormat.gzip) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _archiveNameController,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: strings.archiveName,
                      suffixText: '.${_archiveFormat.extension}',
                    ),
                  ),
                ],
                if (_archiveFormat == ArchiveOutputFormat.zip) ...[
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(strings.protectWithPassword),
                    value: _protectZipWithPassword,
                    onChanged:
                        _busy
                            ? null
                            : (value) =>
                                setState(() => _protectZipWithPassword = value),
                  ),
                  if (_protectZipWithPassword) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _passwordController,
                      enabled: !_busy,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: strings.archivePassword,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPdfComposer(ThemeData theme) {
    final strings = _strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PickerCard(
          icon: Icons.picture_as_pdf_outlined,
          title: _pdfName ?? strings.selectPdfToCompress,
          subtitle:
              _pdfName == null
                  ? strings.browseDevice
                  : strings.pageSize(
                    _formatBytes(_pdfSize ?? 0),
                    strings.pageCount(_pdfPages ?? 0),
                  ),
          onTap: _busy ? null : _pickPdfForCompression,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.compressionPresets,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                RadioListTile<PdfCompressionPreset>(
                  contentPadding: EdgeInsets.zero,
                  value: PdfCompressionPreset.smallFile,
                  groupValue: _pdfPreset,
                  onChanged:
                      _busy
                          ? null
                          : (value) => setState(() => _pdfPreset = value!),
                  title: Text(strings.smallFile),
                  subtitle: Text(strings.smallFileDescription),
                ),
                RadioListTile<PdfCompressionPreset>(
                  contentPadding: EdgeInsets.zero,
                  value: PdfCompressionPreset.balanced,
                  groupValue: _pdfPreset,
                  onChanged:
                      _busy
                          ? null
                          : (value) => setState(() => _pdfPreset = value!),
                  title: Text(strings.balancedCompression),
                  subtitle: Text(strings.balancedCompressionDescription),
                ),
                RadioListTile<PdfCompressionPreset>(
                  contentPadding: EdgeInsets.zero,
                  value: PdfCompressionPreset.highQuality,
                  groupValue: _pdfPreset,
                  onChanged:
                      _busy
                          ? null
                          : (value) => setState(() => _pdfPreset = value!),
                  title: Text(strings.highQualityCompression),
                  subtitle: Text(strings.highQualityCompressionDescription),
                ),
                const SizedBox(height: 4),
                Text(
                  strings.pdfCompressionNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImageComposer(ThemeData theme) {
    final strings = _strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PickerCard(
          icon: Icons.image_outlined,
          title: _imageName ?? strings.selectImageToCompress,
          subtitle:
              _imageName == null
                  ? strings.browseDevice
                  : _formatBytes(_imageSize ?? 0),
          onTap: _busy ? null : _pickImageForCompression,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.compressionPresets,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                RadioListTile<ImageCompressionPreset>(
                  contentPadding: EdgeInsets.zero,
                  value: ImageCompressionPreset.smallFile,
                  groupValue: _imagePreset,
                  onChanged:
                      _busy
                          ? null
                          : (value) => setState(() => _imagePreset = value!),
                  title: Text(strings.smallFile),
                  subtitle: Text(strings.smallFileDescription),
                ),
                RadioListTile<ImageCompressionPreset>(
                  contentPadding: EdgeInsets.zero,
                  value: ImageCompressionPreset.balanced,
                  groupValue: _imagePreset,
                  onChanged:
                      _busy
                          ? null
                          : (value) => setState(() => _imagePreset = value!),
                  title: Text(strings.balancedCompression),
                  subtitle: Text(strings.balancedCompressionDescription),
                ),
                RadioListTile<ImageCompressionPreset>(
                  contentPadding: EdgeInsets.zero,
                  value: ImageCompressionPreset.highQuality,
                  groupValue: _imagePreset,
                  onChanged:
                      _busy
                          ? null
                          : (value) => setState(() => _imagePreset = value!),
                  title: Text(strings.highQualityCompression),
                  subtitle: Text(strings.highQualityCompressionDescription),
                ),
                if ((_imageName ?? '').toLowerCase().endsWith('.png')) ...[
                  const SizedBox(height: 4),
                  Text(
                    strings.pngCompressionNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompressedResultCard(
    ThemeData theme,
    ({
      String displayName,
      String cachePath,
      String? uri,
      String mimeType,
      int originalBytes,
      int compressedBytes,
      HistoryItem? historyItem,
    })
    result,
  ) {
    final strings = _strings;
    final savedPercent =
        result.originalBytes > 0 && result.compressedBytes < result.originalBytes
            ? (((result.originalBytes - result.compressedBytes) /
                        result.originalBytes) *
                    100)
                .round()
            : 0;
    final summary =
        savedPercent > 0
            ? strings.sizeSavedSummary(
              _formatBytes(result.originalBytes),
              _formatBytes(result.compressedBytes),
              savedPercent,
            )
            : strings.sizeSummaryNoShrink(
              _formatBytes(result.originalBytes),
              _formatBytes(result.compressedBytes),
            );

    return Card(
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
                    result.displayName,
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
              summary,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed:
                      () => widget.onPreviewFile(
                        path: result.cachePath,
                        displayName: result.displayName,
                        mimeType: result.mimeType,
                        onShare:
                            () => widget.onShareFile(
                              result.cachePath,
                              result.displayName,
                              result.mimeType,
                            ),
                        onOpenExternally:
                            () => widget.onOpenExternally(
                              result.cachePath,
                              result.displayName,
                              result.mimeType,
                              uri: result.uri,
                            ),
                      ),
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(strings.open),
                ),
                OutlinedButton.icon(
                  onPressed:
                      () => widget.onShareFile(
                        result.cachePath,
                        result.displayName,
                        result.mimeType,
                      ),
                  icon: const Icon(Icons.share_rounded),
                  label: Text(strings.share),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final bytes = await File(result.cachePath).readAsBytes();
                    await saveArtifact(
                      artifact: ConvertedArtifact(
                        bytes: bytes,
                        fileName: result.displayName,
                        mimeType: result.mimeType,
                      ),
                      promptForDestination: true,
                    );
                  },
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

  Widget _buildDecompressSection(ThemeData theme) {
    final strings = _strings;
    final extracted = _extractedArchive;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PickerCard(
          icon: Icons.unarchive_outlined,
          title: extracted?.archiveName ?? strings.selectArchive,
          subtitle: strings.selectArchiveSubtitle,
          onTap: _busy ? null : _pickAndExtractArchive,
        ),
        if (_busy) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LinearProgressIndicator(minHeight: 5),
                  const SizedBox(height: 12),
                  Text(_statusText),
                ],
              ),
            ),
          ),
        ] else if (extracted != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.folder_zip_rounded,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          strings.extractedSummary(
                            extracted.entries.length,
                            _formatBytes(extracted.totalUncompressedBytes),
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (extracted.entries.isEmpty)
                    Text(strings.archiveEmpty)
                  else
                    FilledButton.icon(
                      onPressed: _saveAllExtracted,
                      icon: const Icon(Icons.drive_folder_upload_outlined),
                      label: Text(strings.saveAllToFolder),
                    ),
                ],
              ),
            ),
          ),
          if (extracted.entries.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < extracted.entries.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _extractedEntryTile(extracted.entries[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _extractedEntryTile(ArchiveEntryInfo entry) {
    final path = entry.extractedPath;
    return ListTile(
      leading: const Icon(Icons.insert_drive_file_outlined),
      title: Text(
        entry.relativePath,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(_formatBytes(entry.sizeBytes)),
      onTap:
          path == null
              ? null
              : () => widget.onPreviewFile(
                path: path,
                displayName: entry.displayName,
                mimeType: entry.mimeType,
                onShare:
                    () => widget.onShareFile(
                      path,
                      entry.displayName,
                      entry.mimeType,
                    ),
                onOpenExternally:
                    () => widget.onOpenExternally(
                      path,
                      entry.displayName,
                      entry.mimeType,
                    ),
              ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: _strings.saveCopy,
            onPressed: path == null ? null : () => _saveSingleExtracted(entry),
            icon: const Icon(Icons.save_alt_rounded),
          ),
          IconButton(
            tooltip: _strings.share,
            onPressed:
                path == null
                    ? null
                    : () => widget.onShareFile(
                      path,
                      entry.displayName,
                      entry.mimeType,
                    ),
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(ThemeData theme) {
    return Card(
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
            IconButton(
              tooltip: _strings.dismiss,
              onPressed: () => setState(() => _errorMessage = null),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _PickerCard extends StatelessWidget {
  const _PickerCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primary.withValues(alpha: 0.12),
                child: Icon(icon, color: scheme.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
