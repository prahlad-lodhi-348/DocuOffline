import 'package:docuoffline/features/converter/data/history_item.dart';
import 'package:docuoffline/features/converter/domain/converter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('history persists SAF URI and file metadata', () {
    final item = HistoryItem(
      uri: 'content://com.android.providers.downloads.documents/document/52',
      displayName: 'report.docx',
      sourceName: 'report.pdf',
      mimeType: ConversionFormat.docx.mimeType,
      createdAt: DateTime.utc(2026, 12, 13),
      sizeBytes: 1234,
      savedByUser: true,
      cachePath: '/private/report.docx',
      sourceCachePath: '/private/source.pdf',
      fromFormat: ConversionFormat.pdf,
      toFormat: ConversionFormat.docx,
      pageCount: 3,
      paragraphCount: 8,
    );

    final restored = HistoryItem.fromJson(item.toJson());
    expect(restored.uri, item.uri);
    expect(restored.displayName, item.displayName);
    expect(restored.sourceName, item.sourceName);
    expect(restored.mimeType, item.mimeType);
    expect(restored.createdAt, item.createdAt);
    expect(restored.sizeBytes, item.sizeBytes);
    expect(restored.savedByUser, isTrue);
    expect(restored.fromFormat, ConversionFormat.pdf);
    expect(restored.toFormat, ConversionFormat.docx);
  });
}
