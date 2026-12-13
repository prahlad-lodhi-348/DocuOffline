import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import '../../../core/theme/app_theme.dart';
import '../converter_service.dart';
import '../docx_saver.dart';

class _SessionConversion {
  const _SessionConversion({
    required this.fileName,
    required this.pageCount,
    required this.paragraphCount,
    required this.openablePath,
    required this.docxBytes,
    required this.savedByUser,
  });

  final String fileName;
  final int pageCount;
  final int paragraphCount;
  final String openablePath;
  final Uint8List docxBytes;
  final bool savedByUser;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _converter = ConverterService();
  final _history = <_SessionConversion>[];

  String status = 'Ready to convert photos or PDFs on-device.';
  String? activeSourceName;
  String? errorText;
  _SessionConversion? latestResult;
  bool busy = false;

  String _defaultDocxName(String inputName) {
    final baseName = inputName.replaceAll(RegExp(r'\.[^.]+$'), '').trim();
    return baseName.isEmpty ? 'converted.docx' : '$baseName.docx';
  }

  void _triggerTapHaptic(AppPlatformStyle style) {
    if (style == AppPlatformStyle.ios || style == AppPlatformStyle.android) {
      HapticFeedback.selectionClick();
    }
  }

  Future<void> _convertPhoto(AppPlatformStyle style) async {
    if (busy) return;
    _triggerTapHaptic(style);
    final picked = await FilePicker.platform.pickFiles(type: FileType.image);
    if (picked == null || picked.files.single.path == null) return;
    final file = picked.files.single;

    await _runConversion(
      sourceName: file.name,
      defaultFileName: _defaultDocxName(file.name),
      convert: () => _converter.convertImageToDocx(
        imagePath: file.path!,
        onStatus: _updateStatus,
      ),
    );
  }

  Future<void> _convertPdf(AppPlatformStyle style) async {
    if (busy) return;
    _triggerTapHaptic(style);
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (picked == null || picked.files.single.path == null) return;
    final file = picked.files.single;

    await _runConversion(
      sourceName: file.name,
      defaultFileName: _defaultDocxName(file.name),
      convert: () => _converter.convertPdfToDocx(
        pdfPath: file.path!,
        onStatus: _updateStatus,
      ),
    );
  }

  void _updateStatus(String newStatus) {
    if (mounted) {
      setState(() => status = newStatus);
    }
  }

  Future<void> _runConversion({
    required String sourceName,
    required String defaultFileName,
    required Future<ConversionResult> Function() convert,
  }) async {
    setState(() {
      busy = true;
      activeSourceName = sourceName;
      errorText = null;
      status = 'Preparing...';
    });

    try {
      final result = await convert();
      if (!mounted) return;

      if (result.paragraphCount == 0 || result.docxBytes.isEmpty) {
        setState(() {
          status = 'No readable text was detected in "$sourceName".';
        });
        return;
      }

      setState(() => status = 'Choose where to save $defaultFileName...');
      final saveResult = await saveDocxBytes(
        bytes: result.docxBytes,
        defaultFileName: defaultFileName,
      );
      if (!mounted) return;

      final entry = _SessionConversion(
        fileName: defaultFileName,
        pageCount: result.pageCount,
        paragraphCount: result.paragraphCount,
        openablePath: saveResult.openablePath,
        docxBytes: result.docxBytes,
        savedByUser: saveResult.savedByUser,
      );

      setState(() {
        latestResult = entry;
        _history.insert(0, entry);
        if (_history.length > 6) {
          _history.removeLast();
        }
        status = saveResult.savedByUser
            ? 'Saved $defaultFileName successfully.'
            : 'Save cancelled. A local copy is ready to open.';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          errorText = '$e';
          status = 'Could not complete conversion.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          activeSourceName = null;
        });
      }
    }
  }

  Future<void> _saveCopy(_SessionConversion item) async {
    try {
      final res = await saveDocxBytes(
        bytes: item.docxBytes,
        defaultFileName: item.fileName,
      );
      if (!mounted || !res.savedByUser) return;
      setState(() {
        status = 'Saved another copy of ${item.fileName}.';
      });
    } catch (e) {
      if (mounted) {
        setState(() => errorText = 'Could not save copy: $e');
      }
    }
  }

  Future<void> _openFile(String path) async {
    final res = await OpenFilex.open(path);
    if (res.type != ResultType.done && mounted) {
      setState(() {
        errorText = 'No app found to open .docx (${res.message}). '
            'Your saved file is still in the folder you selected.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = resolvePlatformStyle(theme.platform);
    final isIos = style == AppPlatformStyle.ios;
    final isMacos = style == AppPlatformStyle.macos;

    return Scaffold(
      appBar: _buildAdaptiveAppBar(theme, scheme, style),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final useMacosSplitPane = isMacos && viewport.maxWidth >= 760;
            final scrollPhysics = isIos
                ? const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  )
                : const ClampingScrollPhysics();

            if (useMacosSplitPane) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            physics: scrollPhysics,
                            child: _buildMainColumn(
                              theme: theme,
                              scheme: scheme,
                              style: style,
                              showInlineHistory: false,
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        SizedBox(
                          width: 290,
                          child: _DesktopHistorySidebar(
                            history: _history,
                            busy: busy,
                            onOpen: _openFile,
                            onSaveCopy: _saveCopy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return SingleChildScrollView(
              physics: scrollPhysics,
              padding: EdgeInsets.fromLTRB(
                isIos ? 16 : 20,
                isMacos ? 20 : 10,
                isIos ? 16 : 20,
                28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: _buildMainColumn(
                    theme: theme,
                    scheme: scheme,
                    style: style,
                    showInlineHistory: true,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAdaptiveAppBar(
    ThemeData theme,
    ColorScheme scheme,
    AppPlatformStyle style,
  ) {
    final isIos = style == AppPlatformStyle.ios;
    final isMacos = style == AppPlatformStyle.macos;
    final dividerColor = scheme.outlineVariant.withValues(alpha: 0.45);

    if (isIos) {
      return AppBar(
        toolbarHeight: 54,
        centerTitle: true,
        title: Text(
          'DocuOffline',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _OfflineBadge(theme: theme, style: style, compact: true),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: dividerColor),
        ),
      );
    }

    if (isMacos) {
      return AppBar(
        toolbarHeight: 58,
        title: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  CupertinoIcons.doc_text_fill,
                  color: scheme.primary,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'DocuOffline',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'macOS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: _OfflineBadge(theme: theme, style: style),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: dividerColor),
        ),
      );
    }

    return AppBar(
      toolbarHeight: 66,
      title: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.description_rounded,
                color: scheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'DocuOffline',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: _OfflineBadge(theme: theme, style: style),
        ),
      ],
    );
  }

  Widget _buildMainColumn({
    required ThemeData theme,
    required ColorScheme scheme,
    required AppPlatformStyle style,
    required bool showInlineHistory,
  }) {
    final isIos = style == AppPlatformStyle.ios;
    final isMacos = style == AppPlatformStyle.macos;

    final photoIcon = isIos || isMacos
        ? CupertinoIcons.camera_viewfinder
        : Icons.photo_camera_back_rounded;
    final pdfIcon = isIos || isMacos
        ? CupertinoIcons.doc_richtext
        : Icons.picture_as_pdf_rounded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HeroHeader(theme: theme, scheme: scheme, style: style),
        SizedBox(height: isIos ? 16 : 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 500;
            final photoCard = _ActionCard(
              title: 'Photo → Word',
              subtitle: isMacos
                  ? 'Run Apple Vision OCR on images to build an editable .docx.'
                  : 'Pick or scan a document photo with on-device OCR.',
              badgeText: isIos ? 'PHOTOS · FILES' : 'JPG · PNG · HEIC',
              icon: photoIcon,
              accentColor: scheme.primary,
              style: style,
              enabled: !busy,
              onTap: () => _convertPhoto(style),
            );
            final pdfCard = _ActionCard(
              title: 'PDF → Word',
              subtitle:
                  'Extract selectable text directly or OCR scanned pages automatically.',
              badgeText: 'TEXT & SCANNED PDF',
              icon: pdfIcon,
              accentColor:
                  isIos ? const Color(0xFF30B0C7) : const Color(0xFF0F766E),
              style: style,
              enabled: !busy,
              onTap: () => _convertPdf(style),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: photoCard),
                  const SizedBox(width: 14),
                  Expanded(child: pdfCard),
                ],
              );
            }
            return Column(
              children: [
                photoCard,
                SizedBox(height: isIos ? 10 : 12),
                pdfCard,
              ],
            );
          },
        ),
        SizedBox(height: isIos ? 14 : 16),
        _StatusSection(
          style: style,
          busy: busy,
          status: status,
          activeSourceName: activeSourceName,
          errorText: errorText,
          latestResult: latestResult,
          onDismissError: () => setState(() => errorText = null),
          onOpenLatest: latestResult == null
              ? null
              : () => _openFile(latestResult!.openablePath),
          onSaveAnother:
              latestResult == null ? null : () => _saveCopy(latestResult!),
        ),
        if (showInlineHistory && _history.length > 1) ...[
          const SizedBox(height: 20),
          Text(
            isIos ? 'RECENT IN THIS SESSION' : 'Recent in this session',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              letterSpacing: isIos ? 0.5 : 0.1,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < _history.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: isIos ? 52 : 0,
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      isIos
                          ? CupertinoIcons.doc_text
                          : Icons.article_outlined,
                      color: scheme.primary,
                    ),
                    title: Text(
                      _history[i].fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${_history[i].pageCount} '
                      '${_history[i].pageCount == 1 ? 'page' : 'pages'}'
                      ' · ${_history[i].paragraphCount} paragraphs',
                    ),
                    trailing: IconButton(
                      tooltip: 'Open .docx',
                      icon: Icon(
                        isIos
                            ? CupertinoIcons.share_up
                            : Icons.open_in_new_rounded,
                      ),
                      onPressed: busy
                          ? null
                          : () => _openFile(_history[i].openablePath),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        _LimitationNote(theme: theme, scheme: scheme, style: style),
      ],
    );
  }
}

class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge({
    required this.theme,
    required this.style,
    this.compact = false,
  });

  final ThemeData theme;
  final AppPlatformStyle style;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0E2A21) : const Color(0xFFE7F7EF);
    final fg = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF0D6E48);
    final icon = style == AppPlatformStyle.ios
        ? CupertinoIcons.lock_shield_fill
        : Icons.shield_outlined;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 15, color: fg),
          const SizedBox(width: 5),
          Text(
            '100% Offline',
            style: theme.textTheme.labelMedium?.copyWith(
              color: fg,
              fontSize: compact ? 11 : null,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.theme,
    required this.scheme,
    required this.style,
  });

  final ThemeData theme;
  final ColorScheme scheme;
  final AppPlatformStyle style;

  @override
  Widget build(BuildContext context) {
    final isIos = style == AppPlatformStyle.ios;
    final isMacos = style == AppPlatformStyle.macos;
    final isDark = theme.brightness == Brightness.dark;

    if (isIos) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Convert to Word',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Turn photos and PDFs into editable .docx files privately on your iPhone.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(isMacos ? 18 : 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isMacos ? 12 : 20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1A2236), const Color(0xFF141A29)]
              : [const Color(0xFFEDF2FF), const Color(0xFFF6F8FF)],
        ),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Private, editable Word documents',
            style: (isMacos
                    ? theme.textTheme.titleLarge
                    : theme.textTheme.headlineSmall)
                ?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isMacos
                ? 'Convert local images and PDFs to .docx entirely on your Mac — no uploads, no tracking.'
                : 'Turn photos and PDFs into editable .docx files entirely on your device — works in Airplane Mode.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatefulWidget {
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.icon,
    required this.accentColor,
    required this.style,
    required this.enabled,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String badgeText;
  final IconData icon;
  final Color accentColor;
  final AppPlatformStyle style;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isIos = widget.style == AppPlatformStyle.ios;
    final isMacos = widget.style == AppPlatformStyle.macos;
    final radius = isMacos ? 12.0 : (isIos ? 14.0 : 18.0);

    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: widget.enabled ? 1.0 : 0.55,
        child: Card(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: BorderSide(
              color: _hovered && widget.enabled
                  ? widget.accentColor.withValues(alpha: 0.65)
                  : (theme.cardTheme.shape is RoundedRectangleBorder
                      ? (theme.cardTheme.shape! as RoundedRectangleBorder)
                          .side
                          .color
                      : scheme.outlineVariant),
            ),
          ),
          child: InkWell(
            onTap: widget.enabled ? widget.onTap : null,
            borderRadius: BorderRadius.circular(radius),
            child: Padding(
              padding: EdgeInsets.all(isMacos ? 16 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: widget.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(isMacos ? 10 : 12),
                        ),
                        child: Icon(
                          widget.icon,
                          color: widget.accentColor,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest.withValues(
                                alpha: 0.6,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              widget.badgeText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        isIos
                            ? CupertinoIcons.chevron_right
                            : Icons.arrow_forward_rounded,
                        size: isIos ? 16 : 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusSection extends StatelessWidget {
  const _StatusSection({
    required this.style,
    required this.busy,
    required this.status,
    required this.activeSourceName,
    required this.errorText,
    required this.latestResult,
    required this.onDismissError,
    required this.onOpenLatest,
    required this.onSaveAnother,
  });

  final AppPlatformStyle style;
  final bool busy;
  final String status;
  final String? activeSourceName;
  final String? errorText;
  final _SessionConversion? latestResult;
  final VoidCallback onDismissError;
  final VoidCallback? onOpenLatest;
  final VoidCallback? onSaveAnother;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isApple =
        style == AppPlatformStyle.ios || style == AppPlatformStyle.macos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (errorText != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isApple
                      ? CupertinoIcons.exclamationmark_circle_fill
                      : Icons.error_outline_rounded,
                  color: scheme.onErrorContainer,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    errorText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onErrorContainer,
                      height: 1.35,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onDismissError,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: scheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: busy
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (isApple)
                            const CupertinoActivityIndicator(radius: 9)
                          else
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                              ),
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              activeSourceName ?? 'Converting document...',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: const LinearProgressIndicator(minHeight: 5),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        status,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  )
                : latestResult != null
                    ? _CompletedCardBody(
                        style: style,
                        status: status,
                        result: latestResult!,
                        onOpenLatest: onOpenLatest,
                        onSaveAnother: onSaveAnother,
                      )
                    : Row(
                        children: [
                          Icon(
                            isApple
                                ? CupertinoIcons.info_circle
                                : Icons.info_outline_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              status,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
          ),
        ),
      ],
    );
  }
}

class _CompletedCardBody extends StatelessWidget {
  const _CompletedCardBody({
    required this.style,
    required this.status,
    required this.result,
    required this.onOpenLatest,
    required this.onSaveAnother,
  });

  final AppPlatformStyle style;
  final String status;
  final _SessionConversion result;
  final VoidCallback? onOpenLatest;
  final VoidCallback? onSaveAnother;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isIos = style == AppPlatformStyle.ios;
    final successColor =
        isDark ? const Color(0xFF6EE7B7) : const Color(0xFF0D6E48);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              result.savedByUser
                  ? (isIos
                      ? CupertinoIcons.check_mark_circled_solid
                      : Icons.check_circle_rounded)
                  : (isIos
                      ? CupertinoIcons.doc_text
                      : Icons.description_outlined),
              color: result.savedByUser ? successColor : scheme.primary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                result.fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          status,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _MetricChip(
              icon: isIos ? CupertinoIcons.layers : Icons.layers_outlined,
              label:
                  '${result.pageCount} ${result.pageCount == 1 ? 'page' : 'pages'}',
            ),
            _MetricChip(
              icon: isIos ? CupertinoIcons.text_alignleft : Icons.notes_rounded,
              label: '${result.paragraphCount} paragraphs',
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (isIos)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CupertinoButton.filled(
                padding: const EdgeInsets.symmetric(vertical: 12),
                borderRadius: BorderRadius.circular(12),
                onPressed: onOpenLatest,
                child: const Text('Open converted .docx'),
              ),
              const SizedBox(height: 8),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 10),
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
                onPressed: onSaveAnother,
                child: Text(
                  'Save copy to Files',
                  style: TextStyle(color: scheme.primary),
                ),
              ),
            ],
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onOpenLatest,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('Open converted .docx'),
              ),
              OutlinedButton.icon(
                onPressed: onSaveAnother,
                icon: const Icon(Icons.save_alt_rounded, size: 18),
                label: const Text('Save copy'),
              ),
            ],
          ),
      ],
    );
  }
}

class _DesktopHistorySidebar extends StatelessWidget {
  const _DesktopHistorySidebar({
    required this.history,
    required this.busy,
    required this.onOpen,
    required this.onSaveCopy,
  });

  final List<_SessionConversion> history;
  final bool busy;
  final Future<void> Function(String path) onOpen;
  final Future<void> Function(_SessionConversion item) onSaveCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  CupertinoIcons.clock,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  'Session Files',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (history.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Converted .docx files in this session will appear here for quick access.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              )
            else
              for (var i = 0; i < history.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 16,
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                Row(
                  children: [
                    Icon(
                      CupertinoIcons.doc_text,
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            history[i].fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${history[i].pageCount}p · '
                            '${history[i].paragraphCount} para',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Open .docx',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      onPressed:
                          busy ? null : () => onOpen(history[i].openablePath),
                    ),
                    IconButton(
                      tooltip: 'Save copy',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.save_alt_rounded, size: 17),
                      onPressed: busy ? null : () => onSaveCopy(history[i]),
                    ),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitationNote extends StatelessWidget {
  const _LimitationNote({
    required this.theme,
    required this.scheme,
    required this.style,
  });

  final ThemeData theme;
  final ColorScheme scheme;
  final AppPlatformStyle style;

  @override
  Widget build(BuildContext context) {
    final isApple =
        style == AppPlatformStyle.ios || style == AppPlatformStyle.macos;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(isApple ? 12 : 14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isApple ? CupertinoIcons.slider_horizontal_3 : Icons.tune_rounded,
            size: 16,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Editable text and page breaks are preserved. Complex layouts '
              '(tables, multi-column formatting) may require manual adjustment.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
