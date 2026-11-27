import '../domain/task_repository.dart';
import '../domain/task_request.dart';
import 'api_client.dart';
import 'json.dart';

class ApiTaskRepository implements TaskRepository {
  ApiTaskRepository(this._api);

  final ApiClient _api;

  TaskRequest _task(dynamic json) => TaskRequest(
    id: json['id'] as String,
    category: enumFrom(TaskCategory.values, json['category']),
    details: detailsFrom(json['details'] as Map<String, dynamic>),
    preferredTime: json['preferredTime'] == null
        ? null
        : timeFrom(json['preferredTime']),
    price: json['price'] as int,
    status: enumFrom(TaskStatus.values, json['status']),
    resultNote: json['resultNote'] as String?,
    hasTasker: json['hasTasker'] as bool,
    reported: json['reported'] as bool,
    history: [
      for (final entry in json['history'] as List)
        (
          status: enumFrom(TaskStatus.values, entry['status']),
          update: entry['update'] as String?,
          at: timeFrom(entry['at']),
        ),
    ],
  );

  @override
  Future<TaskBoard> fetchBoard() async {
    final json = await _api.send('GET', '/tasks');
    List<TaskRequest> list(String key) => [
      for (final task in json[key] as List) _task(task),
    ];
    return TaskBoard(
      requests: list('requests'),
      offers: list('offers'),
      jobs: list('jobs'),
    );
  }

  @override
  Future<void> create(
    TaskCategory category,
    Map<TaskField, String> details,
    DateTime? preferredTime,
  ) => _api.send('POST', '/tasks', {
    'category': category.name,
    'details': {for (final e in details.entries) e.key.name: e.value},
    'preferredTime': preferredTime?.toUtc().toIso8601String(),
  });

  @override
  Future<void> act(String taskId, TaskAction action, {String? text}) {
    final path = switch (action) {
      TaskAction.sendUpdate => 'updates',
      TaskAction.report => 'reports',
      _ => action.name,
    };
    return _api.send('POST', '/tasks/$taskId/$path', {'text': ?text});
  }
}
