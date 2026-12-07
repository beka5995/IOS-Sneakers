import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'diary_entry.dart';

class DiaryRepository {
  final SharedPreferences preferences;
  final String key;
  DiaryRepository(this.preferences, {String? accountId})
    : key = 'photo_diary_${accountId ?? 'guest'}_v1';
  List<DiaryEntry> load() {
    final raw = preferences.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => DiaryEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> save(List<DiaryEntry> entries) async {
    if (!await preferences.setString(
      key,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    )) {
      throw StateError('Diary storage is full or unavailable.');
    }
  }
}
