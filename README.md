# DocuOffline

DocuOffline is a privacy-focused, on-device document utility built with Flutter.
It converts, previews, compresses, opens, shares, and manages documents without
requiring a backend or network connection.

The app uses device OCR and local file processing:

- Google ML Kit Text Recognition on Android
- Apple Vision through a macOS MethodChannel
- `pdfrx` and the Dart PDF/image libraries for document processing
- App-private storage for cached files and conversion history

## Features

### Document conversion

The converter supports the following input and output combinations:

| Input | Available outputs |
| --- | --- |
| JPG / PNG / HEIC / HEIF / Image | DOCX, PDF, TXT |
| PDF | DOCX, TXT, JPG, PNG |
| DOCX | PDF, TXT |
| TXT | DOCX, PDF |

- Extracts text directly from searchable PDFs.
- Uses OCR for scanned or image-only PDF pages.
- Runs OCR on sparse PDF text and compares OCR against embedded text before
  selecting the cleaner result.
- Normalizes OCR line spacing and removes duplicate adjacent recognized lines.
- Uses on-device OCR for images.
- Exports every PDF page as a separate JPG or PNG.
- Builds DOCX and PDF artifacts locally.
- Shows conversion progress and supports cancelling a conversion.
- Keeps source and output copies for reuse and sharing.

### File preview

The Open tab can preview or open files selected from the device:

- PDF documents
- JPG, PNG, GIF, WebP, BMP, HEIC, and HEIF images
- DOCX text
- PPTX slide text
- XLSX sheet and cell values
- Pages, Numbers, and Keynote embedded QuickLook PDFs when available
- Plain text and common text formats: TXT, Markdown, CSV, TSV, log, JSON,
  XML, HTML, YAML, INI, and RTF
- ZIP, TAR, GZIP, and BZIP2 archive contents

Office previews show extracted text or cell values, not the original layout or
formatting. Unsupported or too-large files can be opened or shared with a
compatible installed app.

### Compression and size adjustment

The Compress tab contains tools for:

- **Archives:** Create ZIP, TAR.GZ, or GZIP files, choose compression levels,
  and optionally password-protect ZIP archives.
- **PDF:** Compress with Small, Balanced, or High Quality presets, reduce to a
  target size, or upscale with a target minimum size.
- **Images:** Compress JPG/PNG images with Small, Balanced, or High Quality
  presets, reduce to a target size, or upscale within a 4096-pixel maximum
  dimension.
- **Archive extraction:** Inspect archives, extract contents, save extracted
  files individually or as a folder, and handle password-protected ZIP files.

PDF and image processing runs locally and uses controlled rendering quality,
dimensions, and isolate/background compute workers where available.

### File actions and history

- Open files with a compatible app.
- Share cached or externally saved files.
- Rename and remove history entries.
- Save output copies through system file pickers.
- Store an Android Storage Access Framework URI for persistent saved locations.
- Reconvert a cached source file.
- Reopen, share, or save files from conversion history.
- Crop and replace supported Android images.
- Extract archive contents.

### Localization and interface

- English and Hindi localization.
- Light and dark system themes.
- Material 3 responsive layouts.
- Platform-aware Android, iOS-style, and macOS styling.
- Offline status messaging and localized conversion status updates.

## Running locally

### Prerequisites

- Flutter SDK with the Dart SDK constraint from `pubspec.yaml`
- Dart `^3.7.2`
- Android Studio and an Android SDK for Android builds
- Xcode for the macOS build
- Platform-compatible device/emulator or macOS desktop

Install dependencies:

```sh
flutter pub get
```

Generate the localization output when ARB localization files change:

```sh
flutter gen-l10n
```

Run the app:

```sh
flutter run
```

Run on a specific connected device or desktop:

```sh
flutter devices
flutter run -d <device-id>
```

## Build

### Android

```sh
flutter build apk --debug
flutter build apk --release
flutter build appbundle --release
```

The Android release configuration also uses the generated app icon and a
Storage Access Framework implementation for saving to user-selected locations.

### macOS

```sh
flutter build macos --debug
flutter build macos --release
```

The macOS runner contains Apple Vision OCR integration. macOS may require
appropriate signing and entitlements before distributing the application.

## Test and analyze

Run all tests:

```sh
flutter test
```

Run static analysis:

```sh
flutter analyze
```

The test suite includes conversion, DOCX writing, archive operations, file
preview extraction, image resizing/compression, OCR abstraction behavior,
history serialization, and Flutter widget layout/localization tests.

## Project structure

```text
lib/
  core/
    docx/                 DOCX generation helpers
    theme/                Material 3 and platform-aware themes
  features/
    converter/
      data/               History, preview, file opening, and image handling
      domain/             Conversion interfaces and format definitions
      presentation/       Home, conversion, preview, and history UI
      converter_service.dart
      docx_saver.dart
    compression/
      data/               Archive, PDF, and image processing services
      presentation/       Compression and extraction UI
  l10n/
    app_en.arb            English localization
    app_hi.arb            Hindi localization
    generated/            Generated Flutter localization classes
  platform/
    ocr_engine.dart       Android/ML Kit and macOS/Vision OCR abstraction
  main.dart               App entry point and locale/theme setup
android/                  Android runner and native file/SAF integration
macos/                    macOS runner and native Vision OCR integration
test/                     Unit and widget tests
```

## Architecture

- `ConversionFormat` and `Converter` define format and conversion boundaries.
- `ConverterService` extracts text, creates PDF/DOCX/TXT outputs, and renders
  PDF pages to images.
- `OcrEngine` abstracts platform OCR implementations.
- `FilePreviewReader` extracts or identifies preview content for many formats.
- `HistoryRepository` persists conversion metadata as JSON in application
  documents storage.
- `ArchiveService`, `PdfCompressionService`, and `ImageCompressionService`
  provide local processing with safety limits and size controls.
- Native Android code handles Storage Access Framework saves, file sharing,
  external app launching, URI access, and Microsoft Word search.
- Native macOS code exposes Apple Vision OCR to Flutter.

## Privacy and storage

Document conversion and processing are intended to remain on the device. The
application does not upload files to a server and does not contain cloud
authentication or network API integrations.

The app maintains an app-private cache and a JSON conversion-history file.
When a file is saved through the Android system picker, DocuOffline records the
chosen SAF URI and also keeps an app-private copy. Extracted archives use
temporary directories and can be saved by the user afterward.

Archive and extraction limits help protect the app from unsafe or excessively
large inputs. ZIP password protection is supported for creation; extraction
requires the correct password.

## Dependencies

Key packages used by the project:

- `file_picker` - file selection and saving
- `google_mlkit_text_recognition` - Android on-device OCR
- `pdfrx` - PDF opening and rendering
- `pdf` - PDF generation
- `archive` - ZIP, TAR, GZIP, and BZIP2 processing
- `image` - image decoding, encoding, resizing, and compression
- `share_plus` - cross-platform sharing
- `open_filex` - external file opening
- `image_cropper` - Android image cropping
- `xml` - XML and Office package parsing
- `path_provider` - application and temporary storage paths

See [pubspec.yaml](./pubspec.yaml) for exact versions.

## License

DocuOffline is licensed under the [Apache License 2.0](./LICENSE).
