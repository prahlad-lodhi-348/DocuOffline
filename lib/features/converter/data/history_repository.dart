import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'history_item.dart';

class HistoryRepository {
  Future<File> _historyFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/conversion_history.json');
  }

  Future<List<HistoryItem>> load() async {
    final file = await _historyFile();
    if (!await file.exists()) return [];
    final decoded = jsonDecode(await file.readAsString()) as List<dynamic>;
    return decoded
        .map((entry) => HistoryItem.fromJson(entry as Map<String, Object?>))
        .toList();
  }

  Future<void> save(List<HistoryItem> items) async {
    final file = await _historyFile();
    await file.writeAsString(
      jsonEncode(items.map((item) => item.toJson()).toList()),
      flush: true,
    );
  }
}
