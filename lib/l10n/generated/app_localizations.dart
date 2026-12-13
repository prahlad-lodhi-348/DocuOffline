import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi')
  ];

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get hindi;

  /// No description provided for @offlineBadge.
  ///
  /// In en, this message translates to:
  /// **'100% Offline'**
  String get offlineBadge;

  /// No description provided for @offlineSemantic.
  ///
  /// In en, this message translates to:
  /// **'100 percent offline'**
  String get offlineSemantic;

  /// No description provided for @convertTab.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get convertTab;

  /// No description provided for @historyTab.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTab;

  /// No description provided for @openFilesTab.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openFilesTab;

  /// No description provided for @openFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Open and preview files'**
  String get openFilesTitle;

  /// No description provided for @openFilesDescription.
  ///
  /// In en, this message translates to:
  /// **'Browse documents, spreadsheets, presentations, PDFs, images, and text files. Files without an in-app preview can be opened or shared with another app.'**
  String get openFilesDescription;

  /// No description provided for @browseFiles.
  ///
  /// In en, this message translates to:
  /// **'Browse files'**
  String get browseFiles;

  /// No description provided for @convertFrom.
  ///
  /// In en, this message translates to:
  /// **'Convert From'**
  String get convertFrom;

  /// No description provided for @convertTo.
  ///
  /// In en, this message translates to:
  /// **'Convert To'**
  String get convertTo;

  /// No description provided for @image.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get image;

  /// No description provided for @imageExtensions.
  ///
  /// In en, this message translates to:
  /// **'JPG/PNG/HEIC'**
  String get imageExtensions;

  /// No description provided for @swapFormats.
  ///
  /// In en, this message translates to:
  /// **'Swap formats'**
  String get swapFormats;

  /// No description provided for @notSupported.
  ///
  /// In en, this message translates to:
  /// **'Not supported'**
  String get notSupported;

  /// No description provided for @unsupportedHint.
  ///
  /// In en, this message translates to:
  /// **'Unsupported formats are shown in grey.'**
  String get unsupportedHint;

  /// No description provided for @convertPrivately.
  ///
  /// In en, this message translates to:
  /// **'Convert files privately'**
  String get convertPrivately;

  /// No description provided for @onDeviceOnly.
  ///
  /// In en, this message translates to:
  /// **'Your documents stay on this device.'**
  String get onDeviceOnly;

  /// No description provided for @selectFile.
  ///
  /// In en, this message translates to:
  /// **'Select file'**
  String get selectFile;

  /// No description provided for @selectFileSemantics.
  ///
  /// In en, this message translates to:
  /// **'Select a {format} file'**
  String selectFileSemantics(String format);

  /// No description provided for @browseDevice.
  ///
  /// In en, this message translates to:
  /// **'Tap to browse your device'**
  String get browseDevice;

  /// No description provided for @removeSelectedFile.
  ///
  /// In en, this message translates to:
  /// **'Remove selected file'**
  String get removeSelectedFile;

  /// No description provided for @pagesDetectedDuringConversion.
  ///
  /// In en, this message translates to:
  /// **'Pages: detected during conversion'**
  String get pagesDetectedDuringConversion;

  /// No description provided for @pageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{# page} other{# pages}}'**
  String pageCount(int count);

  /// No description provided for @convert.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get convert;

  /// No description provided for @convertingOffline.
  ///
  /// In en, this message translates to:
  /// **'Converting offline…'**
  String get convertingOffline;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @saveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save copy'**
  String get saveCopy;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @searchHistory.
  ///
  /// In en, this message translates to:
  /// **'Search history'**
  String get searchHistory;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @noMatchingFiles.
  ///
  /// In en, this message translates to:
  /// **'No matching files'**
  String get noMatchingFiles;

  /// No description provided for @fileMissing.
  ///
  /// In en, this message translates to:
  /// **'File missing'**
  String get fileMissing;

  /// No description provided for @fileActions.
  ///
  /// In en, this message translates to:
  /// **'File actions'**
  String get fileActions;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @renameFile.
  ///
  /// In en, this message translates to:
  /// **'Rename file'**
  String get renameFile;

  /// No description provided for @fileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get fileName;

  /// No description provided for @reconvert.
  ///
  /// In en, this message translates to:
  /// **'Re-convert'**
  String get reconvert;

  /// No description provided for @removeFromHistory.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get removeFromHistory;

  /// No description provided for @noConversions.
  ///
  /// In en, this message translates to:
  /// **'No conversions yet'**
  String get noConversions;

  /// No description provided for @historyEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Your converted files will appear here.'**
  String get historyEmptyMessage;

  /// No description provided for @paragraphCount.
  ///
  /// In en, this message translates to:
  /// **'{count} paragraphs'**
  String paragraphCount(int count);

  /// No description provided for @conversionType.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String conversionType(String from, String to);

  /// No description provided for @chooseFormats.
  ///
  /// In en, this message translates to:
  /// **'Choose formats and select a file to begin.'**
  String get chooseFormats;

  /// No description provided for @historyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your saved history could not be loaded.'**
  String get historyLoadError;

  /// No description provided for @inputFileMissing.
  ///
  /// In en, this message translates to:
  /// **'This file could not be opened. Please choose another one.'**
  String get inputFileMissing;

  /// No description provided for @inputReadError.
  ///
  /// In en, this message translates to:
  /// **'The selected file could not be read. Please try another.'**
  String get inputReadError;

  /// No description provided for @preparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing offline conversion…'**
  String get preparing;

  /// No description provided for @savingFile.
  ///
  /// In en, this message translates to:
  /// **'Saving {fileName}…'**
  String savingFile(String fileName);

  /// No description provided for @savingImage.
  ///
  /// In en, this message translates to:
  /// **'Saving image {current}/{total}…'**
  String savingImage(int current, int total);

  /// No description provided for @conversionCompleteSaved.
  ///
  /// In en, this message translates to:
  /// **'Conversion complete. Your files are saved.'**
  String get conversionCompleteSaved;

  /// No description provided for @conversionCompletePrivate.
  ///
  /// In en, this message translates to:
  /// **'Conversion complete. A private copy is ready to open.'**
  String get conversionCompletePrivate;

  /// No description provided for @conversionCancelled.
  ///
  /// In en, this message translates to:
  /// **'Conversion cancelled.'**
  String get conversionCancelled;

  /// No description provided for @cancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling conversion…'**
  String get cancelling;

  /// No description provided for @noReadableContent.
  ///
  /// In en, this message translates to:
  /// **'No readable content was found in this file.'**
  String get noReadableContent;

  /// No description provided for @conversionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not convert this file. Check the format and try again.'**
  String get conversionFailed;

  /// No description provided for @saveResultFailed.
  ///
  /// In en, this message translates to:
  /// **'Conversion finished, but the result could not be saved.'**
  String get saveResultFailed;

  /// No description provided for @fileMissingAction.
  ///
  /// In en, this message translates to:
  /// **'This file is missing. Remove it or convert the source again.'**
  String get fileMissingAction;

  /// No description provided for @noAppFound.
  ///
  /// In en, this message translates to:
  /// **'No app found'**
  String get noAppFound;

  /// No description provided for @noAppDescription.
  ///
  /// In en, this message translates to:
  /// **'You can share the file with another app or save another copy.'**
  String get noAppDescription;

  /// No description provided for @shareWithAnotherApp.
  ///
  /// In en, this message translates to:
  /// **'Share/Send to another app'**
  String get shareWithAnotherApp;

  /// No description provided for @playStoreWordWps.
  ///
  /// In en, this message translates to:
  /// **'Find Word/WPS on Play Store'**
  String get playStoreWordWps;

  /// No description provided for @playStoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Play Store could not be opened on this device.'**
  String get playStoreFailed;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be shared.'**
  String get shareFailed;

  /// No description provided for @copyFailed.
  ///
  /// In en, this message translates to:
  /// **'A copy could not be saved.'**
  String get copyFailed;

  /// No description provided for @renameFailed.
  ///
  /// In en, this message translates to:
  /// **'This file could not be renamed.'**
  String get renameFailed;

  /// No description provided for @renameHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'The renamed file could not be saved in history.'**
  String get renameHistoryFailed;

  /// No description provided for @sourceMissing.
  ///
  /// In en, this message translates to:
  /// **'The original file is no longer available to convert again.'**
  String get sourceMissing;

  /// No description provided for @removeHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'This file could not be removed from history.'**
  String get removeHistoryFailed;

  /// No description provided for @statusRecognizingImage.
  ///
  /// In en, this message translates to:
  /// **'Recognizing text offline…'**
  String get statusRecognizingImage;

  /// No description provided for @statusOpeningPdf.
  ///
  /// In en, this message translates to:
  /// **'Opening PDF…'**
  String get statusOpeningPdf;

  /// No description provided for @statusExtractingPage.
  ///
  /// In en, this message translates to:
  /// **'Extracting text… Page {page}/{total}'**
  String statusExtractingPage(int page, int total);

  /// No description provided for @statusOcrPage.
  ///
  /// In en, this message translates to:
  /// **'Extracting text… OCR page {page}/{total}'**
  String statusOcrPage(int page, int total);

  /// No description provided for @statusRenderingPage.
  ///
  /// In en, this message translates to:
  /// **'Rendering page {page}/{total}…'**
  String statusRenderingPage(int page, int total);

  /// No description provided for @statusBuildingDocx.
  ///
  /// In en, this message translates to:
  /// **'Building Word document…'**
  String get statusBuildingDocx;

  /// No description provided for @statusBuildingPdf.
  ///
  /// In en, this message translates to:
  /// **'Building PDF…'**
  String get statusBuildingPdf;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @previewError.
  ///
  /// In en, this message translates to:
  /// **'This file could not be previewed.'**
  String get previewError;

  /// No description provided for @previewNoText.
  ///
  /// In en, this message translates to:
  /// **'No readable text is available in this document.'**
  String get previewNoText;

  /// No description provided for @previewUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file type cannot be previewed here. Try opening it in another app or share it.'**
  String get previewUnsupported;

  /// No description provided for @previewTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is too large to preview in the app.'**
  String get previewTooLarge;

  /// No description provided for @openExternally.
  ///
  /// In en, this message translates to:
  /// **'Open in another app'**
  String get openExternally;

  /// No description provided for @previewTextTitle.
  ///
  /// In en, this message translates to:
  /// **'Document text'**
  String get previewTextTitle;

  /// No description provided for @slideHeading.
  ///
  /// In en, this message translates to:
  /// **'Slide {number}'**
  String slideHeading(int number);

  /// No description provided for @sheetHeading.
  ///
  /// In en, this message translates to:
  /// **'Sheet {number}'**
  String sheetHeading(int number);

  /// No description provided for @pageSize.
  ///
  /// In en, this message translates to:
  /// **'{size} · {pages}'**
  String pageSize(String size, String pages);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'hi': return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
