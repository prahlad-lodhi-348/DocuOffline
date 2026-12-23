import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../data/file_preview_reader.dart';

class FilePreviewPage extends StatefulWidget {
  const FilePreviewPage({
    required this.path,
    required this.displayName,
    required this.mimeType,
    this.onShare,
    this.onOpenExternally,
    this.onCrop,
    this.onCompress,
    this.onExtractArchive,
    super.key,
  });

  final String path;
  final String displayName;
  final String mimeType;
  final VoidCallback? onShare;
  final VoidCallback? onOpenExternally;
  final VoidCallback? onCrop;
  final VoidCallback? onCompress;
  final VoidCallback? onExtractArchive;

  @override
  State<FilePreviewPage> createState() => _FilePreviewPageState();
}

class _FilePreviewPageState extends State<FilePreviewPage> {
  late final Future<FilePreviewContent> _preview;

  @override
  void initState() {
    super.initState();
    _preview = FilePreviewReader().read(
      path: widget.path,
      displayName: widget.displayName,
      mimeType: widget.mimeType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (widget.onCrop case final onCrop?)
            IconButton(
              tooltip: strings.cropImage,
              onPressed: onCrop,
              icon: const Icon(Icons.crop_rounded),
            ),
          if (widget.onCompress case final onCompress?)
            IconButton(
              tooltip: strings.compressImage,
              onPressed: onCompress,
              icon: const Icon(Icons.compress_rounded),
            ),
          if (widget.onOpenExternally case final onOpenExternally?)
            IconButton(
              tooltip: strings.openExternally,
              onPressed: onOpenExternally,
              icon: const Icon(Icons.open_in_new_rounded),
            ),
          if (widget.onShare case final onShare?)
            IconButton(
              tooltip: strings.share,
              onPressed: onShare,
              icon: const Icon(Icons.share_rounded),
            ),
        ],
      ),
      body: _buildPreview(strings),
    );
  }

  Widget _buildPreview(AppLocalizations strings) {
    return FutureBuilder<FilePreviewContent>(
      future: _preview,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint(
            'File preview failed: ${snapshot.error}\n${snapshot.stackTrace}',
          );
          return _PreviewMessage(message: strings.previewError);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final content = snapshot.data!;
        return switch (content.kind) {
          FilePreviewKind.pdf =>
            content.pdfBytes == null
                ? PdfViewer.file(widget.path)
                : PdfViewer.data(
                  content.pdfBytes!,
                  sourceName: '${widget.path}#embedded-preview',
                ),
          FilePreviewKind.image => _buildImagePreview(strings),
          FilePreviewKind.text =>
            content.text == null || content.text!.isEmpty
                ? _PreviewMessage(message: strings.previewNoText)
                : _buildTextPreview(content.text!),
          FilePreviewKind.presentation ||
          FilePreviewKind.spreadsheet => _buildSections(content, strings),
          FilePreviewKind.archive => _buildArchivePreview(content, strings),
          FilePreviewKind.unsupported => _PreviewMessage(
            message: strings.previewUnsupported,
          ),
          FilePreviewKind.tooLarge => _PreviewMessage(
            message: strings.previewTooLarge,
          ),
        };
      },
    );
  }

  Widget _buildImagePreview(AppLocalizations strings) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 6,
          child: Image.file(
            File(widget.path),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              debugPrint('Image preview failed: $error\n$stackTrace');
              return _PreviewMessage(message: strings.previewError);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTextPreview(String text) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          AppLocalizations.of(context).previewTextTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        SelectableText(
          text,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.65),
        ),
      ],
    );
  }

  Widget _buildSections(FilePreviewContent content, AppLocalizations strings) {
    if (content.sections.every((section) => section.text.trim().isEmpty)) {
      return _PreviewMessage(message: strings.previewNoText);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: content.sections.length,
      separatorBuilder: (context, index) => const Divider(height: 32),
      itemBuilder: (context, index) {
        final section = content.sections[index];
        final title =
            content.kind == FilePreviewKind.presentation
                ? strings.slideHeading(section.number)
                : strings.sheetHeading(section.number);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (section.text.isNotEmpty) ...[
              const SizedBox(height: 12),
              SelectableText(
                section.text,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildArchivePreview(
    FilePreviewContent content,
    AppLocalizations strings,
  ) {
    final entries = content.archiveEntries;
    if (entries.isEmpty) {
      return _PreviewMessage(message: strings.archiveEmpty);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.onExtractArchive case final onExtract?)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                onExtract();
              },
              icon: const Icon(Icons.unarchive_rounded),
              label: Text(strings.extractArchiveAction),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final kb = (entry.sizeBytes / 1024).toStringAsFixed(1);
              return ListTile(
                leading: const Icon(Icons.insert_drive_file_outlined),
                title: Text(
                  entry.relativePath,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('$kb KB'),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PreviewMessage extends StatelessWidget {
  const _PreviewMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}
