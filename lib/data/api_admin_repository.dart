import '../domain/admin_repository.dart';
import '../domain/admin_task.dart';
import '../domain/report.dart';
import '../domain/task_request.dart';
import '../domain/tasker_application.dart';
import 'api_client.dart';
import 'json.dart';

class ApiAdminRepository implements AdminRepository {
  ApiAdminRepository(this._api);

  final ApiClient _api;

  Person _person(dynamic json) => (
    name: json['name'] as String,
    phone: json['phone'] as String?,
    deleted: json['deleted'] as bool,
  );

  Person? _optionalPerson(dynamic json) => json == null ? null : _person(json);

  AdminTask _task(dynamic json) => AdminTask(
    id: json['id'] as String,
    category: enumFrom(TaskCategory.values, json['category']),
    details: detailsFrom(json['details'] as Map<String, dynamic>),
    status: enumFrom(TaskStatus.values, json['status']),
    price: json['price'] as int,
    preferredTime: optionalTimeFrom(json['preferredTime']),
    resultNote: json['resultNote'] as String?,
    history: historyFrom(json['events']),
    customer: _person(json['customer']),
    tasker: _optionalPerson(json['tasker']),
    closedBy: _optionalPerson(json['closedBy']),
  );

  Report _report(dynamic json) => Report(
    id: json['id'] as String,
    reason: json['reason'] as String,
    createdAt: timeFrom(json['createdAt']),
    reporter: _person(json['reporter']),
    reported: _person(json['reported']),
    task: _task(json['task']),
    resolution: json['status'] == 'RESOLVED'
        ? (by: _person(json['resolvedBy']), at: timeFrom(json['resolvedAt']))
        : null,
  );

  @override
  Future<List<Applicant>> pendingApplications() async => [
    for (final json in await _api.send('GET', '/admin/applications') as List)
      (
        userId: json['userId'] as String,
        name: json['user']['name'] as String,
        phone: json['user']['phone'] as String,
        application: TaskerApplication(
          contactPhone: json['contactPhone'] as String,
          days: {
            for (final day in json['days'] as List)
              enumFrom(Weekday.values, day),
          },
          fromTime: json['fromTime'] as String,
          toTime: json['toTime'] as String,
          categories: {
            for (final c in json['categories'] as List)
              enumFrom(TaskCategory.values, c),
          },
          areas: json['areas'] as String,
          notes: json['notes'] as String,
        ),
      ),
  ];

  @override
  Future<void> decide(String userId, {required bool approve}) => _api.send(
    'POST',
    '/admin/applications/$userId/${approve ? 'approve' : 'reject'}',
  );

  @override
  Future<List<Report>> reports() async => [
    for (final json in await _api.send('GET', '/admin/reports') as List)
      _report(json),
  ];

  @override
  Future<void> resolve(String reportId) =>
      _api.send('POST', '/admin/reports/$reportId/resolve');

  @override
  Future<List<AdminTask>> tasks() async => [
    for (final json in await _api.send('GET', '/admin/tasks') as List)
      _task(json),
  ];

  @override
  Future<void> cancelTask(String taskId) =>
      _api.send('POST', '/admin/tasks/$taskId/cancel');

  @override
  Future<void> completeTask(String taskId) =>
      _api.send('POST', '/admin/tasks/$taskId/complete');
}
