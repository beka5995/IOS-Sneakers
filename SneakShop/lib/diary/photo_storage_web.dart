import 'dart:convert';
import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Browser blob URLs expire. Persist image bytes with the diary metadata instead.
Future<String> storePhoto(XFile photo, String id) async {
  final bytes = await photo.readAsBytes();
  if (bytes.length > 1500000) {
    throw StateError(
      'Choose an image smaller than 1.5 MB for browser storage.',
    );
  }
  return base64Encode(bytes);
}

Future<void> deletePhoto(String path) async {}
Widget savedPhoto(String path) {
  try {
    return Image.memory(
      base64Decode(path),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
    );
  } catch (_) {
    return const Icon(Icons.broken_image_outlined);
  }
}

Widget previewPhoto(XFile file) => FutureBuilder<Uint8List>(
  future: file.readAsBytes(),
  builder: (context, snapshot) => snapshot.hasData
      ? Image.memory(
          snapshot.data!,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
        )
      : const Icon(Icons.photo_outlined),
);
