import 'dart:typed_data';

import 'place.dart';

/// The phone's location, behind an interface so tests need no GPS.
abstract interface class Locator {
  /// Asks for permission when needed; false if refused or location is off.
  Future<bool> allow();

  Future<GeoPoint?> current();

  /// Positions as the phone moves. With a [backgroundNotice] they keep
  /// coming while the app is not on screen, and the notice stays visible.
  Stream<GeoPoint> watch({String? backgroundNotice});
}

/// A notification that arrived while the app was open. [kind] is the server's
/// reason, such as "message" or "offer".
typedef PushMessage = ({
  String kind,
  String title,
  String body,
  String? taskId,
});

/// Push notifications; absent when Firebase is not set up.
abstract interface class PushNotifications {
  /// Starts receiving. [onAddress] gets the id the server sends to.
  Future<void> start(void Function(String address) onAddress);

  /// Task ids of notifications the user tapped, including one that opened the app.
  Stream<String> get opened;

  /// Notifications that arrive while the app is open, which the phone
  /// does not show by itself.
  Stream<PushMessage> get received;
}

/// Takes or picks a photo, already shrunk; null if the user backed out.
typedef PhotoPicker = Future<Uint8List?> Function({required bool camera});
