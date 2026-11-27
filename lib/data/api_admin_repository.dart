import '../domain/admin_repository.dart';
import '../domain/report.dart';
import '../domain/task_request.dart';
import '../domain/tasker_application.dart';
import 'api_client.dart';
import 'json.dart';

class ApiAdminRepository implements AdminRepository {
  ApiAdminRepository(this._api);

  final ApiClient _api;

  Person _person(dynamic json) =>
      (name: json['name'] as String, phone: json['phone'] as String);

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
  Future<List<Report>> openReports() async => [
    for (final json in await _api.send('GET', '/admin/reports') as List)
      Report(
        id: json['id'] as String,
        reason: json['reason'] as String,
        createdAt: timeFrom(json['createdAt']),
        reporter: _person(json['reporter']),
        reported: _person(json['reported']),
        category: enumFrom(TaskCategory.values, json['task']['category']),
        details: detailsFrom(json['task']['details'] as Map<String, dynamic>),
        taskStatus: enumFrom(TaskStatus.values, json['task']['status']),
      ),
  ];

  @override
  Future<void> resolve(String reportId) =>
      _api.send('POST', '/admin/reports/$reportId/resolve');
}
