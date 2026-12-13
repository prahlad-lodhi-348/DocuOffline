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
}
