import '../domain/converter.dart';

class HistoryItem {
  const HistoryItem({
    required this.uri,
    required this.displayName,
    required this.sourceName,
    required this.mimeType,
    required this.createdAt,
    required this.sizeBytes,
    required this.savedByUser,
    required this.cachePath,
    required this.sourceCachePath,
    required this.fromFormat,
    required this.toFormat,
    required this.pageCount,
    required this.paragraphCount,
    this.isMissing = false,
    this.customLabel,
  });

  final String? uri;
  final String displayName;
  final String sourceName;
  final String mimeType;
  final DateTime createdAt;
  final int sizeBytes;
  final bool savedByUser;
  final String cachePath;
  final String sourceCachePath;
  final ConversionFormat fromFormat;
  final ConversionFormat toFormat;
  final int pageCount;
  final int paragraphCount;
  final bool isMissing;
  final String? customLabel;

  HistoryItem copyWith({
    String? displayName,
    String? cachePath,
    bool? isMissing,
    String? customLabel,
  }) => HistoryItem(
    uri: uri,
    displayName: displayName ?? this.displayName,
    sourceName: sourceName,
    mimeType: mimeType,
    createdAt: createdAt,
    sizeBytes: sizeBytes,
    savedByUser: savedByUser,
    cachePath: cachePath ?? this.cachePath,
    sourceCachePath: sourceCachePath,
    fromFormat: fromFormat,
    toFormat: toFormat,
    pageCount: pageCount,
    paragraphCount: paragraphCount,
    isMissing: isMissing ?? this.isMissing,
    customLabel: customLabel ?? this.customLabel,
  );

  Map<String, Object?> toJson() => {
    'uri': uri,
    'displayName': displayName,
    'sourceName': sourceName,
    'mimeType': mimeType,
    'createdAt': createdAt.toIso8601String(),
    'sizeBytes': sizeBytes,
    'savedByUser': savedByUser,
    'cachePath': cachePath,
    'sourceCachePath': sourceCachePath,
    'fromFormat': fromFormat.name,
    'toFormat': toFormat.name,
    'pageCount': pageCount,
    'paragraphCount': paragraphCount,
    if (customLabel != null) 'customLabel': customLabel,
  };

  factory HistoryItem.fromJson(Map<String, Object?> json) => HistoryItem(
    uri: json['uri'] as String?,
    displayName: json['displayName']! as String,
    sourceName: json['sourceName'] as String? ?? '',
    mimeType: json['mimeType']! as String,
    createdAt: DateTime.parse(json['createdAt']! as String),
    sizeBytes: json['sizeBytes']! as int,
    savedByUser: json['savedByUser'] as bool? ?? false,
    cachePath: json['cachePath']! as String,
    sourceCachePath: json['sourceCachePath']! as String,
    fromFormat: ConversionFormat.values.byName(json['fromFormat']! as String),
    toFormat: ConversionFormat.values.byName(json['toFormat']! as String),
    pageCount: json['pageCount']! as int,
    paragraphCount: json['paragraphCount']! as int,
    customLabel: json['customLabel'] as String?,
  );
}
