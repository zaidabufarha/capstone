import '../domain/task_request.dart';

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
      update: entry['update'] as String?,
      at: timeFrom(entry['at']),
    ),
];
