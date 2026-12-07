import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneaker_app/main.dart';
import 'package:sneaker_app/models/note_item.dart';
import 'package:sneaker_app/providers/vault_provider.dart';
import 'package:sneaker_app/screens/notes_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('NoteItem JSON round trip preserves all fields and Unicode', () {
    const note = NoteItem(
      id: 'one',
      title: 'Купить дәптер',
      dateText: '17.11.2026 10:30',
      isCompleted: true,
    );
    final decoded = NoteItem.fromJson(
      jsonDecode(jsonEncode(note.toJson())) as Map<String, dynamic>,
    );
    expect(decoded.toJson(), note.toJson());
    expect(
      NoteItem.fromJson({'id': 'two', 'title': 'Task'}).isCompleted,
      false,
    );
    expect(() => NoteItem.fromJson({'title': 'No ID'}), throwsFormatException);
  });

  test('empty storage supplies null-safe defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final vault = VaultProvider(await SharedPreferences.getInstance());
    addTearDown(vault.dispose);
    expect(vault.darkMode, false);
    expect(vault.displayName, 'Guest User');
    expect(vault.notes, isEmpty);
  });

  test('theme, name and note CRUD survive state reconstruction', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = VaultProvider(prefs);
    expect(await first.setDarkMode(true), true);
    expect(await first.saveName('  Damir  '), true);
    expect(await first.addNote('First note'), true);
    expect(await first.addNote('Second note'), true);
    final secondId = first.notes.first.id;
    expect(first.notes.map((n) => n.title), ['Second note', 'First note']);
    expect(await first.toggleNote(secondId), true);
    expect(prefs.getBool('app_theme_dark_mode'), true);
    expect(prefs.getString('user_display_name'), 'Damir');
    final stored = jsonDecode(prefs.getString(VaultProvider.notesKey)!) as List;
    expect(stored.length, 2);
    expect(stored.first['isCompleted'], true);
    first.dispose();

    await prefs.reload();
    final reopened = VaultProvider(prefs);
    expect(reopened.darkMode, true);
    expect(reopened.displayName, 'Damir');
    expect(reopened.notes.first.isCompleted, true);
    expect(await reopened.deleteNote(secondId), true);
    reopened.dispose();
    await prefs.reload();
    final last = VaultProvider(prefs);
    addTearDown(last.dispose);
    expect(last.notes.single.title, 'First note');
    expect(await last.saveName('   '), true);
    expect(last.displayName, 'Guest User');
    expect(await last.addNote('  '), false);
    expect(last.notes.length, 1);
  });

  test(
    'malformed storage does not crash or silently overwrite original JSON',
    () async {
      SharedPreferences.setMockInitialValues({
        VaultProvider.notesKey: '{bad json',
      });
      final prefs = await SharedPreferences.getInstance();
      final vault = VaultProvider(prefs);
      addTearDown(vault.dispose);
      expect(vault.notes, isEmpty);
      expect(vault.loadWarning, isNotNull);
      expect(prefs.getString(VaultProvider.notesKey), '{bad json');
      expect(await vault.addNote('Recovered'), true);
      expect(vault.loadWarning, isNull);
    },
  );

  test('valid notes survive mixed invalid records and duplicate IDs', () async {
    SharedPreferences.setMockInitialValues({
      VaultProvider.notesKey: jsonEncode([
        {'id': '1', 'title': 'Keep me', 'isCompleted': true},
        null,
        {'id': '1', 'title': 'Duplicate'},
        {'id': '2', 'title': 'Also keep'},
      ]),
    });
    final vault = VaultProvider(await SharedPreferences.getInstance());
    addTearDown(vault.dispose);
    expect(vault.notes.map((n) => n.title), ['Keep me', 'Also keep']);
    expect(vault.loadWarning, isNotNull);
  });

  testWidgets('saved dark theme is applied on the first app frame', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      VaultProvider.themeKey: true,
      VaultProvider.nameKey: 'Damir',
    });
    final prefs = await SharedPreferences.getInstance();
    final vault = VaultProvider(prefs);
    addTearDown(vault.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vault,
        child: const SneakerApp(home: NotesScreen()),
      ),
    );
    expect(
      Theme.of(tester.element(find.byType(NotesScreen))).brightness,
      Brightness.dark,
    );
    expect(find.text('Hello, Damir'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('usernameField')))
          .controller!
          .text,
      'Damir',
    );
  });

  testWidgets(
    'notes UI saves, toggles and deletes; narrow screen has no overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final vault = VaultProvider(prefs);
      addTearDown(vault.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: vault,
          child: const SneakerApp(home: NotesScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('usernameField')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('usernameField')),
        'Damir',
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('saveNameButton')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('saveNameButton')));
      await tester.pumpAndSettle();
      expect(prefs.getString(VaultProvider.nameKey), 'Damir');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('noteField')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('noteField')),
        'Prepare LAB 11',
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('addNoteButton')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('addNoteButton')));
      await tester.pumpAndSettle();
      final id = vault.notes.single.id;
      final complete = find.byKey(ValueKey('complete_$id'));
      await tester.scrollUntilVisible(
        complete,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(complete);
      await tester.pumpAndSettle();
      expect(vault.notes.single.isCompleted, true);
      final delete = find.byKey(ValueKey('delete_$id'));
      await tester.scrollUntilVisible(
        delete,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(prefs.getString(VaultProvider.notesKey), '[]');
      expect(tester.takeException(), isNull);
    },
  );
}
