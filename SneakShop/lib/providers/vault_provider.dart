import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/note_item.dart';

class VaultProvider extends ChangeNotifier {
  static const themeKey = 'app_theme_dark_mode';
  static const nameKey = 'user_display_name';
  static const notesKey = 'user_notes_json';
  final SharedPreferences _prefs;
  final String _nameKey;
  final String _notesKey;
  late final String _favoritesKey;
  Set<int> favoriteIds = {};
  Future<bool> toggleFavorite(int id) {
    final next = {...favoriteIds};
    if (!next.add(id)) next.remove(id);
    return _commit(
      () => _prefs.setStringList(
        _favoritesKey,
        next.map((v) => v.toString()).toList(),
      ),
      () => favoriteIds = next,
    );
  }

  bool _darkMode = false;
  String _displayName = 'Guest User';
  List<NoteItem> _notes = [];
  bool _saving = false;
  bool _disposed = false;
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  String? _error;
  String? _loadWarning;

  VaultProvider(
    this._prefs, {
    String? accountId,
    String? defaultName,
    bool? initialDark,
  }) : _nameKey = accountId == null ? nameKey : 'account_${accountId}_name',
       _notesKey = accountId == null ? notesKey : 'account_${accountId}_notes' {
    _favoritesKey = 'sneaker_bookmarks_${accountId ?? "guest"}';
    try {
      favoriteIds = (_prefs.getStringList(_favoritesKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
      _darkMode = initialDark ?? _prefs.getBool(themeKey) ?? false;
    } catch (_) {
      _loadWarning = 'Some saved settings could not be read.';
    }
    try {
      _displayName = _prefs.getString(_nameKey) ?? defaultName ?? 'Guest User';
      if (_displayName.trim().isEmpty) _displayName = 'Guest User';
    } catch (_) {
      _loadWarning = 'Some saved settings could not be read.';
    }
    try {
      final raw = _prefs.getString(_notesKey) ?? '[]';
      final decoded = jsonDecode(raw);
      if (decoded is! List) throw const FormatException('Expected notes list');
      final seen = <String>{};
      for (final value in decoded) {
        try {
          if (value is! Map<String, dynamic>) {
            throw const FormatException('Invalid note');
          }
          final note = NoteItem.fromJson(value);
          if (!seen.add(note.id)) throw const FormatException('Duplicate ID');
          _notes.add(note);
        } catch (_) {
          _loadWarning =
              'Some saved notes were unreadable. Valid notes were restored.';
        }
      }
    } catch (_) {
      _loadWarning = 'Saved notes could not be read. The original data is kept until you save new notes.';
    }
  }

  bool get darkMode => _darkMode;
  String get displayName => _displayName;
  List<NoteItem> get notes => List.unmodifiable(_notes);
  bool get saving => _saving;
  String? get error => _error;
  String? get loadWarning => _loadWarning;

  Future<bool> _commit(
    Future<bool> Function() write,
    VoidCallback apply,
  ) async {
    if (_saving) return false;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      if (!await write()) throw StateError('Storage rejected the write');
      apply();
      return true;
    } catch (_) {
      _error = 'Could not save on this device. Please try again.';
      return false;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> setDarkMode(bool value) =>
      _commit(() => _prefs.setBool(themeKey, value), () => _darkMode = value);

  Future<bool> saveName(String value) {
    final name = value.trim().isEmpty ? 'Guest User' : value.trim();
    return _commit(
      () => _prefs.setString(_nameKey, name),
      () => _displayName = name,
    );
  }

  Future<bool> _saveNotes(List<NoteItem> next) {
    final encoded = jsonEncode(next.map((note) => note.toJson()).toList());
    return _commit(() => _prefs.setString(_notesKey, encoded), () {
      _notes = next;
      _loadWarning = null;
    });
  }

  Future<bool> addNote(String value) {
    final title = value.trim();
    if (title.isEmpty) return Future.value(false);
    final now = DateTime.now();
    var number = now.microsecondsSinceEpoch;
    while (_notes.any((note) => note.id == '$number')) {
      number++;
    }
    String two(int n) => n.toString().padLeft(2, '0');
    final note = NoteItem(
      id: '$number',
      title: title,
      dateText:
          '${two(now.day)}.${two(now.month)}.${now.year} ${two(now.hour)}:${two(now.minute)}',
    );
    return _saveNotes([note, ..._notes]);
  }

  Future<bool> toggleNote(String id) => _saveNotes([
    for (final note in _notes)
      if (note.id == id) note.toggle() else note,
  ]);

  Future<bool> deleteNote(String id) =>
      _saveNotes(_notes.where((note) => note.id != id).toList());
}
