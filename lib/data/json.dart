import '../domain/place.dart';
import '../domain/rating.dart';
import '../domain/task_request.dart';
import '../domain/tasker_application.dart';

/// Matches the server's `IN_PROGRESS` style to Dart's `inProgress`.
T enumFrom<T extends Enum>(List<T> values, Object? name) {
  final wanted = (name as String).replaceAll('_', '').toLowerCase();
  return values.firstWhere((v) => v.name.toLowerCase() == wanted);
}

Map<TaskField, String> detailsFrom(Map<String, dynamic> json) => {
  for (final field in TaskField.values)
    if (json[field.name] case final String value) field: value,
};

DateTime timeFrom(Object? value) => DateTime.parse(value as String).toLocal();

DateTime? optionalTimeFrom(Object? value) =>
    value == null ? null : timeFrom(value);

List<StatusEntry> historyFrom(Object? json) => [
  for (final entry in json as List)
    (
      status: enumFrom(TaskStatus.values, entry['status']),
      at: timeFrom(entry['at']),
    ),
];

GeoPoint? pointFrom(Object? json) => json is Map
    ? (
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      )
    : null;

Map<String, double> pointJson(GeoPoint point) => {
  'lat': point.lat,
  'lng': point.lng,
};

double? doubleFrom(Object? value) => (value as num?)?.toDouble();

RatingSummary? ratingFrom(Object? json) => json is Map
    ? (score: doubleFrom(json['score']), count: json['count'] as int)
    : null;

Business businessFrom(dynamic json) => Business(
  id: json['id'] as String,
  categories: {
    for (final c in json['categories'] as List? ?? const [])
      enumFrom(TaskCategory.values, c),
  },
  name: json['name'] as String,
  nameAr: json['nameAr'] as String,
  branch: json['branch'] as String,
  branchAr: json['branchAr'] as String,
  location: pointFrom(json)!,
);

Business? optionalBusinessFrom(Object? json) =>
    json == null ? null : businessFrom(json);

TaskerApplication workFrom(dynamic json) => TaskerApplication(
  contactPhone: json['contactPhone'] as String,
  days: {for (final day in json['days'] as List) enumFrom(Weekday.values, day)},
  fromTime: json['fromTime'] as String,
  toTime: json['toTime'] as String,
  categories: {
    for (final c in json['categories'] as List)
      enumFrom(TaskCategory.values, c),
  },
  home: pointFrom(json['home']),
  followMe: json['followMe'] as bool,
  followInBackground: json['followInBackground'] as bool,
  radiusKm: json['radiusKm'] as int,
  notes: json['notes'] as String,
);

Map<String, Object?> workJson(TaskerApplication work) => {
  'contactPhone': work.contactPhone,
  'days': [for (final day in work.days) day.name],
  'fromTime': work.fromTime,
  'toTime': work.toTime,
  'categories': [for (final c in work.categories) c.name],
  'home': work.home == null ? null : pointJson(work.home!),
  'followMe': work.followMe,
  'followInBackground': work.followInBackground,
  'radiusKm': work.radiusKm,
  'notes': work.notes,
};
