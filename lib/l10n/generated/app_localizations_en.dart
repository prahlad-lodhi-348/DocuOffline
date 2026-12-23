// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get offlineBadge => '100% Offline';

  @override
  String get offlineSemantic => '100 percent offline';

  @override
  String get convertTab => 'Convert';

  @override
  String get historyTab => 'History';

  @override
  String get openFilesTab => 'Open';

  @override
  String get openFilesTitle => 'Open and preview files';

  @override
  String get openFilesDescription => 'Browse documents, spreadsheets, presentations, PDFs, images, and text files. Files without an in-app preview can be opened or shared with another app.';

  @override
  String get browseFiles => 'Browse files';

  @override
  String get convertFrom => 'Convert From';

  @override
  String get convertTo => 'Convert To';

  @override
  String get image => 'Image';

  @override
  String get imageExtensions => 'JPG/PNG/HEIC';

  @override
  String get swapFormats => 'Swap formats';

  @override
  String get notSupported => 'Not supported';

  @override
  String get unsupportedHint => 'Unsupported formats are shown in grey.';

  @override
  String get convertPrivately => 'Convert files privately';

  @override
  String get onDeviceOnly => 'Your documents stay on this device.';

  @override
  String get selectFile => 'Select file';

  @override
  String selectFileSemantics(String format) {
    return 'Select a $format file';
  }

  @override
  String get browseDevice => 'Tap to browse your device';

  @override
  String get removeSelectedFile => 'Remove selected file';

  @override
  String get pagesDetectedDuringConversion => 'Pages: detected during conversion';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# pages',
      one: '# page',
    );
    return '$_temp0';
  }

  @override
  String get convert => 'Convert';

  @override
  String get convertingOffline => 'Converting offline…';

  @override
  String get cancel => 'Cancel';

  @override
  String get open => 'Open';

  @override
  String get share => 'Share';

  @override
  String get saveCopy => 'Save copy';

  @override
  String get retry => 'Retry';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get searchHistory => 'Search history';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get noMatchingFiles => 'No matching files';

  @override
  String get fileMissing => 'File missing';

  @override
  String get fileActions => 'File actions';

  @override
  String get rename => 'Rename';

  @override
  String get renameFile => 'Rename file';

  @override
  String get fileName => 'File name';

  @override
  String get reconvert => 'Re-convert';

  @override
  String get removeFromHistory => 'Remove from history';

  @override
  String get noConversions => 'No conversions yet';

  @override
  String get historyEmptyMessage => 'Your converted files will appear here.';

  @override
  String paragraphCount(int count) {
    return '$count paragraphs';
  }

  @override
  String conversionType(String from, String to) {
    return '$from → $to';
  }

  @override
  String get chooseFormats => 'Choose formats and select a file to begin.';

  @override
  String get historyLoadError => 'Your saved history could not be loaded.';

  @override
  String get inputFileMissing => 'This file could not be opened. Please choose another one.';

  @override
  String get inputReadError => 'The selected file could not be read. Please try another.';

  @override
  String get preparing => 'Preparing offline conversion…';

  @override
  String savingFile(String fileName) {
    return 'Saving $fileName…';
  }

  @override
  String savingImage(int current, int total) {
    return 'Saving image $current/$total…';
  }

  @override
  String get conversionCompleteSaved => 'Conversion complete. Your files are saved.';

  @override
  String get conversionCompletePrivate => 'Conversion complete. A private copy is ready to open.';

  @override
  String get conversionCancelled => 'Conversion cancelled.';

  @override
  String get cancelling => 'Cancelling conversion…';

  @override
  String get noReadableContent => 'No readable content was found in this file.';

  @override
  String get conversionFailed => 'Could not convert this file. Check the format and try again.';

  @override
  String get saveResultFailed => 'Conversion finished, but the result could not be saved.';

  @override
  String get fileMissingAction => 'This file is missing. Remove it or convert the source again.';

  @override
  String get noAppFound => 'No app found';

  @override
  String get noAppDescription => 'You can share the file with another app or save another copy.';

  @override
  String get shareWithAnotherApp => 'Share/Send to another app';

  @override
  String get playStoreWordWps => 'Find Word/WPS on Play Store';

  @override
  String get playStoreFailed => 'Play Store could not be opened on this device.';

  @override
  String get shareFailed => 'The file could not be shared.';

  @override
  String get copyFailed => 'A copy could not be saved.';

  @override
  String get renameFailed => 'This file could not be renamed.';

  @override
  String get renameHistoryFailed => 'The renamed file could not be saved in history.';

  @override
  String get sourceMissing => 'The original file is no longer available to convert again.';

  @override
  String get removeHistoryFailed => 'This file could not be removed from history.';

  @override
  String get statusRecognizingImage => 'Recognizing text offline…';

  @override
  String get statusOpeningPdf => 'Opening PDF…';

  @override
  String statusExtractingPage(int page, int total) {
    return 'Extracting text… Page $page/$total';
  }

  @override
  String statusOcrPage(int page, int total) {
    return 'Extracting text… OCR page $page/$total';
  }

  @override
  String statusRenderingPage(int page, int total) {
    return 'Rendering page $page/$total…';
  }

  @override
  String get statusBuildingDocx => 'Building Word document…';

  @override
  String get statusBuildingPdf => 'Building PDF…';

  @override
  String get preview => 'Preview';

  @override
  String get cropImage => 'Crop image';

  @override
  String get compressImage => 'Compress image';

  @override
  String get compressionPresets => 'Choose compression level';

  @override
  String get smallFile => 'Small file';

  @override
  String get smallFileDescription => 'More compression and a smaller file';

  @override
  String get balancedCompression => 'Balanced';

  @override
  String get balancedCompressionDescription => 'A balance between size and quality';

  @override
  String get highQualityCompression => 'High quality';

  @override
  String get highQualityCompressionDescription => 'Keep more image detail';

  @override
  String get compressingImage => 'Compressing image offline…';

  @override
  String get pngCompressionNote => 'PNG remains lossless; compression may not reduce every image\'s size.';

  @override
  String get imageEditFailed => 'This image could not be edited.';

  @override
  String get previewError => 'This file could not be previewed.';

  @override
  String get previewNoText => 'No readable text is available in this document.';

  @override
  String get previewUnsupported => 'This file type cannot be previewed here. Try opening it in another app or share it.';

  @override
  String get previewTooLarge => 'This file is too large to preview in the app.';

  @override
  String get openExternally => 'Open in another app';

  @override
  String get previewTextTitle => 'Document text';

  @override
  String slideHeading(int number) {
    return 'Slide $number';
  }

  @override
  String sheetHeading(int number) {
    return 'Sheet $number';
  }

  @override
  String pageSize(String size, String pages) {
    return '$size · $pages';
  }

  @override
  String get compressTab => 'Compress';

  @override
  String get compressMode => 'Compress';

  @override
  String get decompressMode => 'Decompress';

  @override
  String get compressTitle => 'Compress & extract offline';

  @override
  String get compressSubtitle => 'Shrink files into archives, reduce PDF or image size, or extract existing archives.';

  @override
  String get compressTargetArchive => 'Archive';

  @override
  String get compressTargetPdf => 'PDF';

  @override
  String get compressTargetImage => 'Image';

  @override
  String get addFiles => 'Add files';

  @override
  String get addFilesSubtitle => 'Select one or multiple files to pack offline';

  @override
  String selectedFilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# files selected',
      one: '# file selected',
    );
    return '$_temp0';
  }

  @override
  String get archiveFormat => 'Archive format';

  @override
  String get compressionLevel => 'Compression level';

  @override
  String get levelFast => 'Fast';

  @override
  String get levelBalanced => 'Balanced';

  @override
  String get levelMaximum => 'Maximum';

  @override
  String get archiveName => 'Archive name';

  @override
  String get protectWithPassword => 'Protect ZIP with password';

  @override
  String get archivePassword => 'ZIP password';

  @override
  String get compressNow => 'Compress now';

  @override
  String get compressingFiles => 'Compressing files offline…';

  @override
  String get compressingPdf => 'Compressing PDF offline…';

  @override
  String statusCompressingPdfPage(int page, int total) {
    return 'Compressing PDF… Page $page/$total';
  }

  @override
  String get pdfCompressionNote => 'Pages are rasterized offline at reduced resolution to shrink scanned or image-heavy PDFs.';

  @override
  String get selectPdfToCompress => 'Select PDF to compress';

  @override
  String get selectImageToCompress => 'Select JPG or PNG image';

  @override
  String sizeSavedSummary(String before, String after, int percent) {
    return '$before → $after ($percent% smaller)';
  }

  @override
  String sizeSummaryNoShrink(String before, String after) {
    return '$before → $after';
  }

  @override
  String get selectArchive => 'Select archive';

  @override
  String get selectArchiveSubtitle => 'Extract ZIP, TAR, TAR.GZ, TGZ, GZ, or BZ2 offline';

  @override
  String get extractingArchive => 'Extracting archive offline…';

  @override
  String get saveAllToFolder => 'Save all to folder';

  @override
  String savedFilesToFolder(int count) {
    return 'Saved $count files to the selected folder.';
  }

  @override
  String extractedSummary(int count, String size) {
    return '$count files · $size extracted';
  }

  @override
  String get archiveEmpty => 'This archive does not contain any files.';

  @override
  String get extractArchiveAction => 'Extract files';

  @override
  String get enterZipPassword => 'Enter ZIP password';

  @override
  String get incorrectZipPassword => 'Incorrect password. Please try again.';

  @override
  String get unlock => 'Unlock';

  @override
  String get gzipSingleFileHint => 'GZIP compresses 1 file at a time. Select 1 file or choose ZIP / TAR.GZ.';

  @override
  String get compressFailed => 'Compression failed. Check the selected files and try again.';

  @override
  String get extractFailed => 'Could not extract this archive. The file may be corrupted or unsupported.';

  @override
  String get saveFolderFailed => 'Could not save files to the selected folder.';

  @override
  String get sizeDirectionReduce => 'Reduce size';

  @override
  String get sizeDirectionIncrease => 'Increase size';

  @override
  String get reduceByPreset => 'Preset';

  @override
  String get reduceByTargetSize => 'Target size';

  @override
  String get targetSizeLabel => 'Target size';

  @override
  String get targetUnitKb => 'KB';

  @override
  String get targetUnitMb => 'MB';

  @override
  String get enterValidTargetSize => 'Enter a valid positive target size.';

  @override
  String get increaseScaleLabel => 'Resolution scale';

  @override
  String get optionalMinSize => 'Minimum target size (optional)';

  @override
  String get increasingSize => 'Increasing file size offline…';

  @override
  String get reduceSizeNow => 'Reduce size';

  @override
  String get increaseSizeNow => 'Increase size';

  @override
  String sizeIncreasedSummary(String before, String after, int percent) {
    return '$before → $after ($percent% larger)';
  }

  @override
  String get imageUpscaleNote => 'Upscales resolution and saves at maximum quality to increase file size without corrupting the image.';
}
