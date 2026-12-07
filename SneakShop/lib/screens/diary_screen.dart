import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/auth_provider.dart';
import '../diary/device_service.dart';
import '../diary/diary_entry.dart';
import '../diary/diary_repository.dart';
import '../diary/photo_storage.dart';

class DiaryScreen extends StatefulWidget {
  final DiaryDeviceService? device;
  final DiaryRepository? repository;
  const DiaryScreen({super.key, this.device, this.repository});
  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  late final DiaryDeviceService _device = widget.device ?? DiaryDeviceService();
  DiaryRepository? _repository;
  final _caption = TextEditingController();
  List<DiaryEntry> _entries = [];
  XFile? _photo;
  Position? _position;
  DateTime? _timestamp;
  bool _busy = false, _loading = true;
  String? _loadError;
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final accountId = widget.repository == null
          ? context.read<AuthProvider>().user?.id
          : null;
      final repository =
          widget.repository ??
          DiaryRepository(
            await SharedPreferences.getInstance(),
            accountId: accountId,
          );
      final entries = repository.load();
      if (!mounted) return;
      setState(() {
        _repository = repository;
        _entries = entries;
        _loadError = null;
      });
      final recovered = await _device.recover();
      if (mounted && recovered != null) {
        setState(() {
          _photo = recovered;
          _timestamp = DateTime.now();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadError = 'Could not open diary or recover photo. Retry; existing entries are kept.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on DeviceFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          duration: const Duration(seconds: 8),
          action: error.locationSettings || error.appSettings
              ? SnackBarAction(
                  label: 'Settings',
                  onPressed: () async {
                    try {
                      final opened = error.locationSettings
                          ? await _device.openGpsSettings()
                          : await _device.openSettings();
                      if (!opened) {
                        _message('Open device or browser settings manually.');
                      }
                    } catch (_) {
                      _message('Open device or browser settings manually.');
                    }
                  },
                )
              : null,
        ),
      );
    } on TimeoutException {
      _message('GPS timed out. Move near a window or outdoors and retry.');
    } catch (_) {
      _message(
        'Operation failed. Check permissions and free storage, then retry.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(ImageSource source) => _run(() async {
    final photo = await _device.pick(source);
    if (!mounted || photo == null) return;
    setState(() {
      _photo = photo;
      _position = null;
      _timestamp = DateTime.now();
    });
  });
  Future<void> _gps() => _run(() async {
    final position = await _device.locate();
    if (mounted) setState(() => _position = position);
  });
  Future<void> _save() => _run(() async {
    final photo = _photo;
    final position = _position;
    if (photo == null || position == null || _caption.text.trim().isEmpty) {
      _message('Choose a photo, fetch GPS and enter a caption first.');
      return;
    }
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final path = await storePhoto(photo, id);
    final entry = DiaryEntry(
      id: id,
      photoPath: path,
      caption: _caption.text.trim(),
      timestamp: _timestamp ?? DateTime.now(),
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      altitude: position.altitude,
    );
    final next = [entry, ..._entries];
    try {
      await _repository!.save(next);
    } catch (_) {
      await deletePhoto(path);
      rethrow;
    }
    if (!mounted) return;
    setState(() {
      _entries = next;
      _photo = null;
      _position = null;
      _timestamp = null;
      _caption.clear();
    });
    _message('Entry saved offline on this device.');
  });
  Future<void> _delete(DiaryEntry entry) => _run(() async {
    final next = _entries.where((e) => e.id != entry.id).toList();
    await _repository!.save(next);
    if (mounted) setState(() => _entries = next);
    await deletePhoto(entry.photoPath);
  });
  String _time(DateTime time) => time.toLocal().toString().split('.').first;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Photo Diary')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _loadError != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_loadError!),
                  TextButton(
                    onPressed: () {
                      setState(() => _loading = true);
                      _initialize();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          )
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Narxoz Geotagged Photo Diary',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              if (kIsWeb)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Browser: allow location access. Camera availability depends on the browser/device. Native camera and GPS defense should use a phone.',
                  ),
                ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 230,
                  child: ColoredBox(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    child: _photo == null
                        ? const Center(
                            child: Icon(Icons.add_a_photo_outlined, size: 64),
                          )
                        : previewPhoto(_photo!),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take Photo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Pick Gallery'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_busy) const Center(child: CircularProgressIndicator()),
              OutlinedButton.icon(
                onPressed: _busy ? null : _gps,
                icon: const Icon(Icons.location_on),
                label: const Text('Fetch GPS'),
              ),
              if (_position != null)
                Text(
                  'Latitude: ${_position!.latitude.toStringAsFixed(6)}\nLongitude: ${_position!.longitude.toStringAsFixed(6)}\nAccuracy: ± ${_position!.accuracy.toStringAsFixed(1)} m\nAltitude: ${_position!.altitude.toStringAsFixed(1)} m',
                ),
              if (_timestamp != null) Text('Timestamp: ${_time(_timestamp!)}'),
              const SizedBox(height: 16),
              TextField(
                controller: _caption,
                enabled: !_busy,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Caption'),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save),
                label: const Text('Save Entry'),
              ),
              const Divider(height: 32),
              Text(
                'Diary Entries (${_entries.length})',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No entries yet. Save your first moment.'),
                ),
              for (final entry in _entries)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 140,
                          width: double.infinity,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: savedPhoto(entry.photoPath),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          entry.caption,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${entry.latitude.toStringAsFixed(6)}, ${entry.longitude.toStringAsFixed(6)}\nAccuracy: ± ${entry.accuracy.toStringAsFixed(1)} m · Altitude: ${entry.altitude.toStringAsFixed(1)} m\n${_time(entry.timestamp)}',
                        ),
                        TextButton.icon(
                          onPressed: _busy ? null : () => _delete(entry),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete entry'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
  );
}
