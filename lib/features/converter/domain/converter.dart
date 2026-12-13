import 'dart:typed_data';

enum ConversionFormat { pdf, image, docx, txt, jpg, png }

extension ConversionFormatLabel on ConversionFormat {
  String get label => switch (this) {
    ConversionFormat.pdf => 'PDF',
    ConversionFormat.image => 'Image',
    ConversionFormat.docx => 'DOCX',
    ConversionFormat.txt => 'TXT',
    ConversionFormat.jpg => 'JPG',
    ConversionFormat.png => 'PNG',
  };

  String get mimeType => switch (this) {
    ConversionFormat.pdf => 'application/pdf',
    ConversionFormat.image => 'image/*',
    ConversionFormat.docx =>
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    ConversionFormat.txt => 'text/plain',
    ConversionFormat.jpg => 'image/jpeg',
    ConversionFormat.png => 'image/png',
  };

  String get extension => switch (this) {
    ConversionFormat.pdf => 'pdf',
    ConversionFormat.image => 'image',
    ConversionFormat.docx => 'docx',
    ConversionFormat.txt => 'txt',
    ConversionFormat.jpg => 'jpg',
    ConversionFormat.png => 'png',
  };
}

class ConversionInput {
  const ConversionInput({
    required this.path,
    required this.displayName,
    required this.format,
  });

  final String path;
  final String displayName;
  final ConversionFormat format;
}

class ConvertedArtifact {
  const ConvertedArtifact({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;
  final String mimeType;
}

class ConversionResult {
  const ConversionResult({
    required this.artifacts,
    required this.paragraphCount,
    required this.pageCount,
  });

  final List<ConvertedArtifact> artifacts;
  final int paragraphCount;
  final int pageCount;
}

abstract interface class Converter {
  bool canConvert(ConversionFormat from, ConversionFormat to);

  Future<ConversionResult> convert(
    ConversionInput input,
    ConversionFormat to, {
    required void Function(String status) onStatus,
    required bool Function() isCancelled,
  });
}
