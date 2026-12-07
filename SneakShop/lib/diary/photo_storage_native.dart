import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<String> storePhoto(XFile photo, String id) async {
  final dir = await getApplicationDocumentsDirectory();
  final folder = Directory('${dir.path}/diary');
  await folder.create(recursive: true);
  final name = 'diary/$id.jpg';
  await File('${dir.path}/$name')
      .writeAsBytes(await photo.readAsBytes(), flush: true);
  return name;
}

Future<void> deletePhoto(String path) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$path');
  if (await file.exists()) await file.delete();
}

Widget savedPhoto(String path) => FutureBuilder<Directory>(
  future: getApplicationDocumentsDirectory(),
  builder: (context, snapshot) => snapshot.hasData
      ? Image.file(
          File('${snapshot.data!.path}/$path'),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
        )
      : const Center(child: CircularProgressIndicator()),
);
Widget previewPhoto(XFile file) => Image.file(
  File(file.path),
  fit: BoxFit.cover,
  errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
);
