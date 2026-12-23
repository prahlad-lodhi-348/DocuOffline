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
  String get cropImage => 'इमेज क्रॉप करें';

  @override
  String get compressImage => 'इमेज कंप्रेस करें';

  @override
  String get compressionPresets => 'कंप्रेशन स्तर चुनें';

  @override
  String get smallFile => 'छोटी फ़ाइल';

  @override
  String get smallFileDescription => 'ज़्यादा कंप्रेशन, छोटी फ़ाइल';

  @override
  String get balancedCompression => 'संतुलित';

  @override
  String get balancedCompressionDescription => 'फ़ाइल आकार और गुणवत्ता का संतुलन';

  @override
  String get highQualityCompression => 'बेहतर गुणवत्ता';

  @override
  String get highQualityCompressionDescription => 'इमेज की ज़्यादा बारीकियाँ रखें';

  @override
  String get compressingImage => 'इमेज ऑफ़लाइन कंप्रेस हो रही है…';

  @override
  String get pngCompressionNote => 'PNG की गुणवत्ता कम नहीं होगी; हर इमेज का आकार कम हो, यह ज़रूरी नहीं।';

  @override
  String get imageEditFailed => 'इस इमेज को एडिट नहीं किया जा सका।';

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

  @override
  String get compressTab => 'कंप्रेस';

  @override
  String get compressMode => 'कंप्रेस';

  @override
  String get decompressMode => 'डीकंप्रेस';

  @override
  String get compressTitle => 'ऑफ़लाइन कंप्रेस और एक्सट्रैक्ट';

  @override
  String get compressSubtitle => 'फ़ाइलों को आर्काइव में छोटा करें, PDF या इमेज का आकार घटाएँ, या आर्काइव खोलें।';

  @override
  String get compressTargetArchive => 'आर्काइव';

  @override
  String get compressTargetPdf => 'PDF';

  @override
  String get compressTargetImage => 'इमेज';

  @override
  String get addFiles => 'फ़ाइलें जोड़ें';

  @override
  String get addFilesSubtitle => 'ऑफ़लाइन पैक करने के लिए एक या अधिक फ़ाइलें चुनें';

  @override
  String selectedFilesCount(int count) {
    return '$count फ़ाइलें चुनी गईं';
  }

  @override
  String get archiveFormat => 'आर्काइव फ़ॉर्मैट';

  @override
  String get compressionLevel => 'कंप्रेशन स्तर';

  @override
  String get levelFast => 'तेज़';

  @override
  String get levelBalanced => 'संतुलित';

  @override
  String get levelMaximum => 'अधिकतम';

  @override
  String get archiveName => 'आर्काइव का नाम';

  @override
  String get protectWithPassword => 'ZIP को पासवर्ड से सुरक्षित करें';

  @override
  String get archivePassword => 'ZIP पासवर्ड';

  @override
  String get compressNow => 'कंप्रेस करें';

  @override
  String get compressingFiles => 'फ़ाइलें ऑफ़लाइन कंप्रेस हो रही हैं…';

  @override
  String get compressingPdf => 'PDF ऑफ़लाइन कंप्रेस हो रही है…';

  @override
  String statusCompressingPdfPage(int page, int total) {
    return 'PDF कंप्रेस हो रही है… पेज $page/$total';
  }

  @override
  String get pdfCompressionNote => 'स्कैन या भारी PDF का आकार घटाने के लिए पेज कम रिज़ॉल्यूशन पर ऑफ़लाइन रेंडर किए जाते हैं।';

  @override
  String get selectPdfToCompress => 'कंप्रेस करने के लिए PDF चुनें';

  @override
  String get selectImageToCompress => 'JPG या PNG इमेज चुनें';

  @override
  String sizeSavedSummary(String before, String after, int percent) {
    return '$before → $after ($percent% छोटा)';
  }

  @override
  String sizeSummaryNoShrink(String before, String after) {
    return '$before → $after';
  }

  @override
  String get selectArchive => 'आर्काइव चुनें';

  @override
  String get selectArchiveSubtitle => 'ZIP, TAR, TAR.GZ, TGZ, GZ या BZ2 ऑफ़लाइन एक्सट्रैक्ट करें';

  @override
  String get extractingArchive => 'आर्काइव ऑफ़लाइन एक्सट्रैक्ट हो रहा है…';

  @override
  String get saveAllToFolder => 'सभी फ़ोल्डर में सेव करें';

  @override
  String savedFilesToFolder(int count) {
    return 'चुने हुए फ़ोल्डर में $count फ़ाइलें सेव हुईं।';
  }

  @override
  String extractedSummary(int count, String size) {
    return '$count फ़ाइलें · $size एक्सट्रैक्ट हुईं';
  }

  @override
  String get archiveEmpty => 'इस आर्काइव में कोई फ़ाइल नहीं है।';

  @override
  String get extractArchiveAction => 'फ़ाइलें एक्सट्रैक्ट करें';

  @override
  String get enterZipPassword => 'ZIP पासवर्ड दर्ज करें';

  @override
  String get incorrectZipPassword => 'गलत पासवर्ड। कृपया फिर से प्रयास करें।';

  @override
  String get unlock => 'खोलें';

  @override
  String get gzipSingleFileHint => 'GZIP एक समय में 1 फ़ाइल कंप्रेस करता है। 1 फ़ाइल चुनें या ZIP / TAR.GZ चुनें।';

  @override
  String get compressFailed => 'कंप्रेशन विफल रहा। चुनी हुई फ़ाइलें जाँचकर फिर कोशिश करें।';

  @override
  String get extractFailed => 'यह आर्काइव एक्सट्रैक्ट नहीं हो सका। फ़ाइल खराब या असमर्थित हो सकती है।';

  @override
  String get saveFolderFailed => 'चुने हुए फ़ोल्डर में फ़ाइलें सेव नहीं हो सकीं।';

  @override
  String get sizeDirectionReduce => 'आकार घटाएँ';

  @override
  String get sizeDirectionIncrease => 'आकार बढ़ाएँ';

  @override
  String get reduceByPreset => 'प्रीसेट';

  @override
  String get reduceByTargetSize => 'लक्ष्य आकार';

  @override
  String get targetSizeLabel => 'लक्ष्य आकार';

  @override
  String get targetUnitKb => 'KB';

  @override
  String get targetUnitMb => 'MB';

  @override
  String get enterValidTargetSize => 'कृपया एक सही सकारात्मक लक्ष्य आकार दर्ज करें।';

  @override
  String get increaseScaleLabel => 'रिज़ॉल्यूशन स्केल';

  @override
  String get optionalMinSize => 'न्यूनतम लक्ष्य आकार (वैकल्पिक)';

  @override
  String get increasingSize => 'फ़ाइल का आकार ऑफ़लाइन बढ़ाया जा रहा है…';

  @override
  String get reduceSizeNow => 'आकार घटाएँ';

  @override
  String get increaseSizeNow => 'आकार बढ़ाएँ';

  @override
  String sizeIncreasedSummary(String before, String after, int percent) {
    return '$before → $after ($percent% बड़ा)';
  }

  @override
  String get imageUpscaleNote => 'इमेज को खराब किए बिना आकार बढ़ाने के लिए रिज़ॉल्यूशन और क्वालिटी अधिकतम की जाती है।';
}
