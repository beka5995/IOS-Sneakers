// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/vault_provider.dart';
import '../widgets/secure_vault_card.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  late final TextEditingController _name;
  final _note = TextEditingController();
  String? _noteError;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: context.read<VaultProvider>().displayName,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final vault = context.read<VaultProvider>();
    final saved = await vault.saveName(_name.text);
    if (!mounted || !saved) return;
    _name.text = vault.displayName;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Name saved')));
  }

  Future<void> _addNote() async {
    if (_note.text.trim().isEmpty) {
      setState(() => _noteError = 'Enter a note first.');
      return;
    }
    final saved = await context.read<VaultProvider>().addNote(_note.text);
    if (!mounted || !saved) return;
    _note.clear();
    setState(() => _noteError = null);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final vault = context.watch<VaultProvider>();
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Notes & Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Hello, ${vault.displayName}',
                  key: const ValueKey('profileHeader'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text('Your notes and preferences stay on this device.'),
                const SizedBox(height: 20),
                const SecureVaultCard(),
                Card(
                  child: SwitchListTile(
                    key: const ValueKey('darkModeSwitch'),
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Applies to the whole app'),
                    value: vault.darkMode,
                    onChanged: vault.saving
                        ? null
                        : (value) {
                            vault.setDarkMode(value);
                          },
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('usernameField'),
                  controller: _name,
                  maxLength: 60,
                  enabled: !vault.saving,
                  decoration: const InputDecoration(labelText: 'Username'),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (!vault.saving) _saveName();
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    key: const ValueKey('saveNameButton'),
                    onPressed: vault.saving ? null : _saveName,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save'),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'My notes (${vault.notes.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('noteField'),
                  controller: _note,
                  minLines: 1,
                  maxLines: 3,
                  maxLength: 300,
                  enabled: !vault.saving,
                  decoration: InputDecoration(
                    labelText: 'New note',
                    errorText: _noteError,
                  ),
                  onChanged: (_) {
                    if (_noteError != null) setState(() => _noteError = null);
                  },
                ),
                FilledButton.icon(
                  key: const ValueKey('addNoteButton'),
                  onPressed: vault.saving ? null : _addNote,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Note'),
                ),
                const SizedBox(height: 12),
                Text(
                  vault.saving
                      ? 'Saving…'
                      : vault.error != null
                      ? 'Changes were not saved'
                      : 'Saved on this device',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                if (vault.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      vault.error!,
                      style: TextStyle(color: colors.error),
                    ),
                  ),
                if (vault.loadWarning != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(vault.loadWarning!),
                  ),
                const SizedBox(height: 16),
                if (vault.notes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.note_alt_outlined, size: 48),
                        SizedBox(height: 12),
                        Text('No notes yet. Add your first note.'),
                      ],
                    ),
                  ),
                for (final note in vault.notes)
                  Card(
                    key: ValueKey('note_${note.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            key: ValueKey('complete_${note.id}'),
                            value: note.isCompleted,
                            onChanged: vault.saving
                                ? null
                                : (_) {
                                    vault.toggleNote(note.id);
                                  },
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    note.title,
                                    style: TextStyle(
                                      decoration: note.isCompleted
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    note.dateText,
                                    style: TextStyle(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            key: ValueKey('delete_${note.id}'),
                            tooltip: 'Delete note',
                            onPressed: vault.saving
                                ? null
                                : () {
                                    vault.deleteNote(note.id);
                                  },
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
