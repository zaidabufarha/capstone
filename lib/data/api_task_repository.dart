import 'dart:typed_data';

import '../domain/chat.dart';
import '../domain/place.dart';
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
    preferredTime: optionalTimeFrom(json['preferredTime']),
    price: json['price'] as int,
    status: enumFrom(TaskStatus.values, json['status']),
    resultNote: json['resultNote'] as String?,
    hasTasker: json['hasTasker'] as bool,
    reported: json['reported'] as bool,
    closedBy: json['closedBy'] == null
        ? null
        : enumFrom(Closer.values, json['closedBy']),
    business: optionalBusinessFrom(json['business']),
    pickup: pointFrom(json['pickup']),
    tripKm: doubleFrom(json['tripKm']),
    distanceKm: doubleFrom(json['distanceKm']),
    alert: json['alert'] as bool,
    myRating: json['myRating'] as int?,
    otherRating: ratingFrom(json['otherRating']),
    taskerLocation: switch (json['taskerLocation']) {
      final Map<String, dynamic> at => (
        point: pointFrom(at)!,
        at: timeFrom(at['at']),
      ),
      _ => null,
    },
    history: historyFrom(json['history']),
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

  Map<String, Object?> _place(TaskDraft draft) => {
    'category': draft.category.name,
    'businessId': draft.business?.id,
    'pickup': draft.pickup == null ? null : pointJson(draft.pickup!),
  };

  @override
  Future<Quote> quote(TaskDraft draft) async {
    final json = await _api.send('POST', '/tasks/quote', _place(draft));
    return (price: json['price'] as int, tripKm: doubleFrom(json['tripKm']));
  }

  @override
  Future<void> create(TaskDraft draft) => _api.send('POST', '/tasks', {
    ..._place(draft),
    'details': {for (final e in draft.details.entries) e.key.name: e.value},
    'preferredTime': draft.preferredTime?.toUtc().toIso8601String(),
  });

  @override
  Future<void> act(String taskId, TaskAction action, {String? text}) {
    final path = action == TaskAction.report ? 'reports' : action.name;
    return _api.send('POST', '/tasks/$taskId/$path', {'text': ?text});
  }

  @override
  Future<void> rate(String taskId, int stars) =>
      _api.send('POST', '/tasks/$taskId/rating', {'stars': stars});

  @override
  Future<List<ChatMessage>> messages(String taskId) async => [
    for (final m in await _api.send('GET', '/tasks/$taskId/messages') as List)
      ChatMessage(
        id: m['id'] as int,
        mine: m['mine'] as bool,
        text: m['text'] as String?,
        imageId: m['imageId'] as String?,
        at: timeFrom(m['at']),
      ),
  ];

  @override
  Future<void> sendMessage(
    String taskId, {
    String? text,
    Uint8List? photo,
  }) async {
    final imageId = photo == null ? null : await _api.upload(photo);
    await _api.send('POST', '/tasks/$taskId/messages', {
      'text': ?text,
      'imageId': ?imageId,
    });
  }

  @override
  Future<List<Business>> businesses() async => [
    for (final b in await _api.send('GET', '/places/businesses') as List)
      businessFrom(b),
  ];

  @override
  Future<List<PlaceSuggestion>> searchPlaces(
    String query,
    String language,
  ) async => [
    for (final p
        in await _api.send(
              'GET',
              '/places/search?q=${Uri.encodeQueryComponent(query)}&lang=$language',
            )
            as List)
      (
        id: p['id'] as String,
        main: p['main'] as String,
        secondary: p['secondary'] as String,
      ),
  ];

  @override
  Future<PickedPlace> placeLocation(String placeId, String language) async {
    final json = await _api.send(
      'GET',
      '/places/${Uri.encodeComponent(placeId)}?lang=$language',
    );
    return (point: pointFrom(json)!, address: json['address'] as String);
  }

  @override
  Future<Uint8List> image(String imageId) => _api.download('/images/$imageId');
}
