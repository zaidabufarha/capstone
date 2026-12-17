import 'dart:typed_data';

import '../domain/admin_repository.dart';
import '../domain/admin_task.dart';
import '../domain/chat.dart';
import '../domain/report.dart';
import '../domain/task_request.dart';
import '../domain/tasker_application.dart';
import 'api_client.dart';
import '../domain/rating.dart';
import 'json.dart';

class ApiAdminRepository implements AdminRepository {
  ApiAdminRepository(this._api);

  final ApiClient _api;

  Person _person(dynamic json) => (
    name: json['name'] as String,
    phone: json['phone'] as String?,
    deleted: json['deleted'] as bool,
    rating: ratingFrom(json['rating']),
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
    business: optionalBusinessFrom(json['business']),
    pickup: pointFrom(json['pickup']),
    tripKm: doubleFrom(json['tripKm']),
    starsForTasker: json['starsForTasker'] as int?,
    starsForCustomer: json['starsForCustomer'] as int?,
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
        application: workFrom(json),
        photoIds: (
          front: json['idFrontId'] as String,
          back: json['idBackId'] as String,
          selfie: json['selfieId'] as String,
        ),
        rating: ratingFrom(json['rating']) ?? noRatings,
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

  @override
  Future<List<ChatMessage>> messages(String taskId) async => [
    for (final m
        in await _api.send('GET', '/admin/tasks/$taskId/messages') as List)
      ChatMessage(
        id: m['id'] as int,
        mine: m['fromCustomer'] as bool,
        text: m['text'] as String?,
        imageId: m['imageId'] as String?,
        at: timeFrom(m['at']),
      ),
  ];

  @override
  Future<Uint8List> image(String imageId) => _api.download('/images/$imageId');
}
