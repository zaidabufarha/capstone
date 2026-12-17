import 'dart:typed_data';

import 'place.dart';
import 'rating.dart';
import 'task_request.dart';

/// In Jordanian week order.
enum Weekday { sat, sun, mon, tue, wed, thu, fri }

/// A tasker's work settings: sent with the application, editable once approved.
class TaskerApplication {
  const TaskerApplication({
    required this.contactPhone,
    required this.days,
    required this.fromTime,
    required this.toTime,
    required this.categories,
    required this.radiusKm,
    this.home,
    this.followMe = false,
    this.followInBackground = false,
    this.notes = '',
  });

  final String contactPhone;
  final Set<Weekday> days;

  /// 24-hour "HH:mm", Amman time.
  final String fromTime;
  final String toTime;
  final Set<TaskCategory> categories;

  /// Offers within [radiusKm] of [home] and/or of where the tasker is.
  final GeoPoint? home;
  final bool followMe;

  /// Keep sending the location while the app is closed.
  final bool followInBackground;
  final int radiusKm;
  final String notes;
}

/// Front and back of the Jordanian ID card, and a selfie holding it.
typedef IdPhotos = ({Uint8List front, Uint8List back, Uint8List selfie});

/// A pending application as an admin sees it.
typedef Applicant = ({
  String userId,
  String name,
  String phone,
  TaskerApplication application,
  ({String front, String back, String selfie}) photoIds,
  RatingSummary rating,
});
