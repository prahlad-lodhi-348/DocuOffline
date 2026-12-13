// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get language => 'भाषा';

  @override
  String get english => 'English';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get offlineBadge => '100% ऑफ़लाइन';

  @override
  String get offlineSemantic => '100 प्रतिशत ऑफ़लाइन';

  @override
  String get convertTab => 'कन्वर्ट';

  @override
  String get historyTab => 'इतिहास';

  @override
  String get openFilesTab => 'खोलें';

  @override
  String get openFilesTitle => 'फ़ाइलें खोलें और प्रीव्यू करें';

  @override
  String get openFilesDescription => 'दस्तावेज़, स्प्रेडशीट, प्रेज़ेंटेशन, PDF, इमेज और टेक्स्ट फ़ाइलें चुनें। जिन फ़ाइलों का ऐप में प्रीव्यू नहीं हो सकता, उन्हें दूसरे ऐप में खोलें या शेयर करें।';

  @override
  String get browseFiles => 'फ़ाइलें ब्राउज़ करें';

  @override
  String get convertFrom => 'किस फ़ॉर्मैट से';

  @override
  String get convertTo => 'किस फ़ॉर्मैट में';

  @override
  String get image => 'इमेज';

  @override
  String get imageExtensions => 'JPG/PNG/HEIC';

  @override
  String get swapFormats => 'फ़ॉर्मैट बदलें';

  @override
  String get notSupported => 'समर्थित नहीं';

  @override
  String get unsupportedHint => 'असमर्थित फ़ॉर्मैट धूसर रंग में दिखते हैं।';

  @override
  String get convertPrivately => 'फ़ाइलें निजी रूप से कन्वर्ट करें';

  @override
  String get onDeviceOnly => 'आपके दस्तावेज़ इसी डिवाइस पर रहते हैं।';

  @override
  String get selectFile => 'फ़ाइल चुनें';

  @override
  String selectFileSemantics(String format) {
    return '$format फ़ाइल चुनें';
  }

  @override
  String get browseDevice => 'डिवाइस से फ़ाइल चुनने के लिए टैप करें';

  @override
  String get removeSelectedFile => 'चुनी हुई फ़ाइल हटाएँ';

  @override
  String get pagesDetectedDuringConversion => 'पेज: कन्वर्ज़न के दौरान गिने जाएँगे';

  @override
  String pageCount(int count) {
    return '$count पेज';
  }

  @override
  String get convert => 'कन्वर्ट';

  @override
  String get convertingOffline => 'ऑफ़लाइन कन्वर्ट हो रहा है…';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get open => 'खोलें';

  @override
  String get share => 'शेयर करें';

  @override
  String get saveCopy => 'कॉपी सेव करें';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get dismiss => 'बंद करें';

  @override
  String get searchHistory => 'इतिहास खोजें';

  @override
  String get clearSearch => 'खोज मिटाएँ';

  @override
  String get noMatchingFiles => 'कोई मिलती-जुलती फ़ाइल नहीं';

  @override
  String get fileMissing => 'फ़ाइल नहीं मिली';

  @override
  String get fileActions => 'फ़ाइल के विकल्प';

  @override
  String get rename => 'नाम बदलें';

  @override
  String get renameFile => 'फ़ाइल का नाम बदलें';

  @override
  String get fileName => 'फ़ाइल का नाम';

  @override
  String get reconvert => 'फिर से कन्वर्ट करें';

  @override
  String get removeFromHistory => 'इतिहास से हटाएँ';

  @override
  String get noConversions => 'अभी कोई कन्वर्ज़न नहीं';

  @override
  String get historyEmptyMessage => 'कन्वर्ट की गई फ़ाइलें यहाँ दिखेंगी।';

  @override
  String paragraphCount(int count) {
    return '$count पैराग्राफ़';
  }

  @override
  String conversionType(String from, String to) {
    return '$from → $to';
  }

  @override
  String get chooseFormats => 'शुरू करने के लिए फ़ॉर्मैट चुनें और फ़ाइल चुनें।';

  @override
  String get historyLoadError => 'सेव किया गया इतिहास लोड नहीं हो सका।';

  @override
  String get inputFileMissing => 'यह फ़ाइल खुल नहीं सकी। कृपया दूसरी फ़ाइल चुनें।';

  @override
  String get inputReadError => 'चुनी हुई फ़ाइल पढ़ी नहीं जा सकी। दूसरी फ़ाइल आज़माएँ।';

  @override
  String get preparing => 'ऑफ़लाइन कन्वर्ज़न तैयार हो रहा है…';

  @override
  String savingFile(String fileName) {
    return '$fileName सेव हो रही है…';
  }

  @override
  String savingImage(int current, int total) {
    return 'इमेज सेव हो रही है $current/$total…';
  }

  @override
  String get conversionCompleteSaved => 'कन्वर्ज़न पूरा। फ़ाइलें सेव हो गई हैं।';

  @override
  String get conversionCompletePrivate => 'कन्वर्ज़न पूरा। निजी कॉपी खोलने के लिए तैयार है।';

  @override
  String get conversionCancelled => 'कन्वर्ज़न रद्द किया गया।';

  @override
  String get cancelling => 'कन्वर्ज़न रद्द हो रहा है…';

  @override
  String get noReadableContent => 'इस फ़ाइल में पढ़ने योग्य सामग्री नहीं मिली।';

  @override
  String get conversionFailed => 'फ़ाइल कन्वर्ट नहीं हुई। फ़ॉर्मैट जाँचकर फिर कोशिश करें।';

  @override
  String get saveResultFailed => 'कन्वर्ज़न पूरा हुआ, लेकिन फ़ाइल सेव नहीं हो सकी।';

  @override
  String get fileMissingAction => 'फ़ाइल नहीं मिली। इसे हटाएँ या मूल फ़ाइल फिर से कन्वर्ट करें।';

  @override
  String get noAppFound => 'कोई ऐप नहीं मिला';

  @override
  String get noAppDescription => 'फ़ाइल किसी दूसरे ऐप में शेयर करें या एक और कॉपी सेव करें।';

  @override
  String get shareWithAnotherApp => 'दूसरे ऐप में शेयर/भेजें';

  @override
  String get playStoreWordWps => 'Play Store में Word/WPS खोजें';

  @override
  String get playStoreFailed => 'इस डिवाइस पर Play Store नहीं खुल सका।';

  @override
  String get shareFailed => 'फ़ाइल शेयर नहीं हो सकी।';

  @override
  String get copyFailed => 'कॉपी सेव नहीं हो सकी।';

  @override
  String get renameFailed => 'फ़ाइल का नाम नहीं बदला जा सका।';

  @override
  String get renameHistoryFailed => 'बदली हुई फ़ाइल का नाम इतिहास में सेव नहीं हुआ।';

  @override
  String get sourceMissing => 'मूल फ़ाइल उपलब्ध नहीं है, इसलिए फिर से कन्वर्ट नहीं कर सकते।';

  @override
  String get removeHistoryFailed => 'फ़ाइल इतिहास से नहीं हटाई जा सकी।';

  @override
  String get statusRecognizingImage => 'ऑफ़लाइन टेक्स्ट पहचाना जा रहा है…';

  @override
  String get statusOpeningPdf => 'PDF खोली जा रही है…';

  @override
  String statusExtractingPage(int page, int total) {
    return 'टेक्स्ट निकाला जा रहा है… पेज $page/$total';
  }

  @override
  String statusOcrPage(int page, int total) {
    return 'टेक्स्ट निकाला जा रहा है… OCR पेज $page/$total';
  }

  @override
  String statusRenderingPage(int page, int total) {
    return 'पेज रेंडर हो रहा है $page/$total…';
  }

  @override
  String get statusBuildingDocx => 'Word दस्तावेज़ बनाया जा रहा है…';

  @override
  String get statusBuildingPdf => 'PDF बनाई जा रही है…';

  @override
  String get preview => 'प्रीव्यू';

  @override
  String get previewError => 'इस फ़ाइल का प्रीव्यू नहीं दिखाया जा सका।';

  @override
  String get previewNoText => 'इस दस्तावेज़ में पढ़ने योग्य टेक्स्ट नहीं है।';

  @override
  String get previewUnsupported => 'इस फ़ाइल का प्रीव्यू यहाँ नहीं हो सकता। इसे दूसरे ऐप में खोलें या शेयर करें।';

  @override
  String get previewTooLarge => 'यह फ़ाइल ऐप में प्रीव्यू करने के लिए बहुत बड़ी है।';

  @override
  String get openExternally => 'दूसरे ऐप में खोलें';

  @override
  String get previewTextTitle => 'दस्तावेज़ का टेक्स्ट';

  @override
  String slideHeading(int number) {
    return 'स्लाइड $number';
  }

  @override
  String sheetHeading(int number) {
    return 'शीट $number';
  }

  @override
  String pageSize(String size, String pages) {
    return '$size · $pages';
  }
}
