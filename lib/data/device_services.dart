import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/device.dart';
import '../domain/place.dart';

class GeolocatorLocator implements Locator {
  const GeolocatorLocator();

  @override
  Future<bool> allow() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  @override
  Future<GeoPoint?> current() async {
    if (!await allow()) return null;
    final p = await Geolocator.getCurrentPosition();
    return (lat: p.latitude, lng: p.longitude);
  }

  // A foreground service keeps positions coming when the app is hidden, with
  // only the while-in-use permission, as long as it starts while on screen.
  @override
  Stream<GeoPoint> watch({String? backgroundNotice}) =>
      Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          distanceFilter: 50,
          intervalDuration: const Duration(seconds: 20),
          foregroundNotificationConfig: backgroundNotice == null
              ? null
              : ForegroundNotificationConfig(
                  notificationTitle: 'Mashawir',
                  notificationText: backgroundNotice,
                  enableWakeLock: true,
                  setOngoing: true,
                ),
        ),
      ).map((p) => (lat: p.latitude, lng: p.longitude));
}

class FirebasePush implements PushNotifications {
  final _messaging = FirebaseMessaging.instance;

  // Kept for the app's lifetime: every login registers the same address.
  // shortcut: a rotated address is missed until restart, fine while rare.
  late final Future<String> _address = _register();
  var _initialHandled = false;

  Future<String> _register() async {
    // Also asks for Android 13's notification permission.
    await _messaging.requestPermission();
    final address = _messaging.onRegistered.first;
    await _messaging.register();
    return address;
  }

  @override
  Future<void> start(void Function(String address) onAddress) async =>
      onAddress(await _address);

  @override
  Stream<String> get opened async* {
    // The tap that launched the app counts once, not again after a re-login.
    final initial = _initialHandled
        ? null
        : await _messaging.getInitialMessage();
    _initialHandled = true;
    if (initial case final message?) {
      if (message.data['taskId'] case final String id) yield id;
    }
    await for (final message in FirebaseMessaging.onMessageOpenedApp) {
      if (message.data['taskId'] case final String id) yield id;
    }
  }

  @override
  Stream<PushMessage> get received => FirebaseMessaging.onMessage.map(
    (m) => (
      kind: m.data['kind'] as String? ?? '',
      title: m.notification?.title ?? '',
      body: m.notification?.body ?? '',
      taskId: m.data['taskId'] as String?,
    ),
  );
}

/// Shrinks photos on the phone; the server takes up to 2 MB.
Future<Uint8List?> pickPhoto({required bool camera}) async {
  final file = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
  );
  return file?.readAsBytes();
}
