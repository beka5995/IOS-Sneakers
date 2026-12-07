import 'dart:io';
import 'dart:convert';
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneaker_app/diary/device_service.dart';
import 'package:sneaker_app/diary/diary_entry.dart';
import 'package:sneaker_app/diary/diary_repository.dart';
import 'package:sneaker_app/diary/photo_storage_native.dart' as photos;
import 'package:sneaker_app/screens/diary_screen.dart';

Position position() => Position(
  latitude: 43.238949,
  longitude: 76.889709,
  timestamp: DateTime(2026, 11, 28),
  accuracy: 12.4,
  altitude: 800,
  altitudeAccuracy: 2,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

class FakeGps extends GeolocatorPlatform {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission response = LocationPermission.whileInUse;
  int requests = 0, fixes = 0;
  LocationSettings? settings;
  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return response;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    fixes++;
    settings = locationSettings;
    return position();
  }
}

class FakePermission extends PermissionHandlerPlatform {
  PermissionStatus status = PermissionStatus.granted;
  @override
  Future<Map<Permission, PermissionStatus>> requestPermissions(
    List<Permission> permissions,
  ) async => {for (final p in permissions) p: status};
}

class FakePicker extends ImagePicker {
  ImageSource? source;
  int? quality;
  double? width;
  XFile? result;
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.source = source;
    quality = imageQuality;
    width = maxWidth;
    return result;
  }
}

class FakePaths extends PathProviderPlatform {
  final String directory;
  FakePaths(this.directory);
  @override
  Future<String?> getApplicationDocumentsPath() async => directory;
}

class FakeDevice extends DiaryDeviceService {
  XFile? photo;
  Completer<Position>? pending;
  DeviceFailure? failure;
  @override
  Future<XFile?> recover() async => null;
  @override
  Future<XFile?> pick(ImageSource source) async => photo;
  @override
  Future<Position> locate() async {
    if (failure != null) throw failure!;
    return pending == null ? position() : pending!.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeGps gps;
  late FakePermission permission;
  late Directory directory;
  late GeolocatorPlatform oldGps;
  late PermissionHandlerPlatform oldPermission;
  late PathProviderPlatform oldPaths;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    oldGps = GeolocatorPlatform.instance;
    gps = FakeGps();
    GeolocatorPlatform.instance = gps;
    oldPermission = PermissionHandlerPlatform.instance;
    permission = FakePermission();
    PermissionHandlerPlatform.instance = permission;
    directory = await Directory.systemTemp.createTemp('diary-test-');
    oldPaths = PathProviderPlatform.instance;
    PathProviderPlatform.instance = FakePaths(directory.path);
  });
  tearDown(() async {
    GeolocatorPlatform.instance = oldGps;
    PermissionHandlerPlatform.instance = oldPermission;
    PathProviderPlatform.instance = oldPaths;
    await directory.delete(recursive: true);
  });
  test(
    'GPS disabled never requests a position and offers location settings',
    () async {
      gps.enabled = false;
      await expectLater(
        DiaryDeviceService().locate(),
        throwsA(
          isA<DeviceFailure>().having(
            (e) => e.locationSettings,
            'settings',
            true,
          ),
        ),
      );
      expect(gps.fixes, 0);
    },
  );
  test('GPS denial is handled; permanent denial offers app settings', () async {
    gps.permission = LocationPermission.denied;
    gps.response = LocationPermission.denied;
    await expectLater(
      DiaryDeviceService().locate(),
      throwsA(isA<DeviceFailure>()),
    );
    expect(gps.requests, 1);
    expect(gps.fixes, 0);
    gps.permission = LocationPermission.deniedForever;
    await expectLater(
      DiaryDeviceService().locate(),
      throwsA(
        isA<DeviceFailure>().having((e) => e.appSettings, 'settings', true),
      ),
    );
    expect(gps.requests, 1);
  });
  test('GPS grant requests high accuracy with a bounded timeout', () async {
    gps.permission = LocationPermission.denied;
    final result = await DiaryDeviceService().locate();
    expect(result.latitude, 43.238949);
    expect(result.accuracy, 12.4);
    expect(gps.requests, 1);
    expect(gps.settings!.accuracy, LocationAccuracy.high);
    expect(gps.settings!.timeLimit, const Duration(seconds: 25));
  });
  test(
    'camera and gallery use quality 80 and width 1080; cancellation is safe',
    () async {
      final picker = FakePicker();
      final device = DiaryDeviceService(picker: picker);
      for (final source in ImageSource.values) {
        expect(await device.pick(source), isNull);
        expect(picker.source, source);
        expect(picker.quality, 80);
        expect(picker.width, 1080);
      }
      permission.status = PermissionStatus.permanentlyDenied;
      await expectLater(
        device.pick(ImageSource.camera),
        throwsA(
          isA<DeviceFailure>().having((e) => e.appSettings, 'settings', true),
        ),
      );
    },
  );
  test(
    'native photo is copied out of picker cache and survives source deletion',
    () async {
      final source = File('${directory.path}/temporary.jpg');
      await source.writeAsBytes([1, 2, 3]);
      final path = await photos.storePhoto(XFile(source.path), 'test');
      await source.delete();
      expect(await File('${directory.path}/$path').readAsBytes(), [1, 2, 3]);
      await photos.deletePhoto(path);
      expect(await File('${directory.path}/$path').exists(), false);
    },
  );
  test('diary metadata survives reload and is isolated by account', () async {
    final prefs = await SharedPreferences.getInstance();
    final repository = DiaryRepository(prefs, accountId: 'one');
    final entry = DiaryEntry(
      id: '1',
      photoPath: 'diary/1.jpg',
      caption: 'Campus',
      timestamp: DateTime(2026, 11, 28),
      latitude: 43,
      longitude: 76,
      accuracy: 12.4,
      altitude: 800,
    );
    await repository.save([entry]);
    await prefs.reload();
    expect(DiaryRepository(prefs, accountId: 'one').load(), [entry]);
    expect(DiaryRepository(prefs, accountId: 'two').load(), isEmpty);
    await prefs.setString(repository.key, '{broken');
    expect(repository.load, throwsFormatException);
    expect(prefs.getString(repository.key), '{broken');
  });
  testWidgets(
    'diary UI shows GPS spinner, coordinates, save and restored feed',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final file = File('${directory.path}/photo.png');
      await tester.runAsync(
        () => file.writeAsBytes(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFgAI/ScLbtAAAAABJRU5ErkJggg==',
          ),
        ),
      );
      final device = FakeDevice()
        ..photo = XFile(file.path)
        ..pending = Completer<Position>();
      final repo = DiaryRepository(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        MaterialApp(
          home: DiaryScreen(device: device, repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pick Gallery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fetch GPS'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      device.pending!.complete(position());
      await tester.pumpAndSettle();
      expect(find.textContaining('Latitude: 43.238949'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Campus');
      await tester.ensureVisible(find.text('Save Entry'));
      // Start file IO in real async time; fake widget time cannot complete IO.
      await tester.runAsync(() async {
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save Entry'),
            )
            .onPressed!();
        for (var attempt = 0; attempt < 100 && repo.load().isEmpty; attempt++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(repo.load(), hasLength(1));
      });
      await tester.pumpAndSettle();
      expect(repo.load().single.caption, 'Campus');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: DiaryScreen(device: device, repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Campus'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Campus'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('diary denial displays a settings action without crashing', (
    tester,
  ) async {
    final device = FakeDevice()
      ..failure = const DeviceFailure('Enable GPS', locationSettings: true);
    final repo = DiaryRepository(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MaterialApp(
        home: DiaryScreen(device: device, repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Fetch GPS'));
    await tester.tap(find.text('Fetch GPS'));
    await tester.pumpAndSettle();
    expect(find.text('Enable GPS'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
