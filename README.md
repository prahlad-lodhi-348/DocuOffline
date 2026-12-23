# DocuOffline

DocuOffline converts documents locally. OCR, PDF extraction/rendering, and file
generation run on-device; the app does not require network access.

## Supported conversions

| Input | Output |
| --- | --- |
| JPG / PNG / HEIC / HEIF image | DOCX, PDF, TXT |
| PDF | DOCX, TXT, JPG, PNG |
| DOCX | PDF, TXT |
| TXT | DOCX, PDF |

PDF image export creates one output image per page. Scanned PDFs and images use
the on-device OCR engine. Unsupported input/output combinations are disabled
in the format selector.

## Using the app

Use **Open** to choose a file for preview without converting it. Use **Convert**
to choose supported input/output formats and convert a file. Converted files
can be opened or shared from the result card or later from History.

The app stores a private copy for preview and sharing. On Android, you can also
save a copy to a folder chosen through the system file picker.

## Language and preview

Use the language menu in the app bar to switch manually between English and
Hindi (English is the default). The in-app preview supports PDF and images,
selectable text formats, DOCX text, PPTX slide text, and XLSX cell values.
Pages, Numbers, and Keynote files can show an embedded QuickLook PDF when
available. Other formats, including legacy Office files, can be opened or
shared with a compatible installed app. Office previews show extracted content,
not the original document layout or formatting.

Image previews include a crop tool on Android. JPG and PNG images can also be
compressed with Small, Balanced, and High quality presets. PNG compression is
lossless. Edited images are saved as new copies; originals are not overwritten.

## Saved files

The app keeps an app-private copy for opening and sharing, and records the
Storage Access Framework URI when a user saves to a chosen Android location.
Conversion history is stored locally and includes a shortcut to reconvert the
cached source file.

## Run and test

```sh
flutter pub get
flutter gen-l10n
flutter test
flutter analyze
flutter run
```

Build Android APKs:

```sh
flutter build apk --debug
flutter build apk --release
```
