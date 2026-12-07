import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class DeviceFailure implements Exception {
  final String message;
  final bool locationSettings, appSettings;
  const DeviceFailure(
    this.message, {
    this.locationSettings = false,
    this.appSettings = false,
  });
}

class DiaryDeviceService {
  final ImagePicker picker;
  DiaryDeviceService({ImagePicker? picker}) : picker = picker ?? ImagePicker();
  Future<XFile?> pick(ImageSource source) async {
    if (!kIsWeb && source == ImageSource.camera) {
      final result = await Permission.camera.request();
      if (!result.isGranted) {
        throw DeviceFailure(
          'Camera permission denied. You can still choose a gallery photo.',
          appSettings: result.isPermanentlyDenied,
        );
      }
    }
    // System photo picker grants access only to the selected image; no blanket
    // Android storage permission is needed for that workflow.
    try {
      return await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );
    } on PlatformException catch (error) {
      if (error.code.contains('access_denied') ||
          error.code.contains('access_restricted')) {
        throw const DeviceFailure(
          'Photo access denied. Enable access in app settings.',
          appSettings: true,
        );
      }
      rethrow;
    }
  }

  Future<XFile?> recover() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final response = await picker.retrieveLostData();
    if (response.exception != null) throw response.exception!;
    return response.files?.isNotEmpty == true ? response.files!.first : null;
  }

  Future<Position> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const DeviceFailure(
        'Location services are off. Enable GPS and try again.',
        locationSettings: true,
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const DeviceFailure(
        'Location permission is blocked. Enable it in app settings.',
        appSettings: true,
      );
    }
    if (permission == LocationPermission.denied) {
      throw const DeviceFailure(
        'Location permission denied. Tap Fetch GPS to try again.',
      );
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 25),
      ),
    );
  }

  Future<bool> openGpsSettings() => Geolocator.openLocationSettings();
  Future<bool> openSettings() => openAppSettings();
}
