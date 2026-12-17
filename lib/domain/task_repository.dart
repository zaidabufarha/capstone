import 'dart:typed_data';

import 'chat.dart';
import 'place.dart';
import 'task_request.dart';

abstract interface class TaskRepository {
  Future<TaskBoard> fetchBoard();

  /// The price the server will charge for [draft].
  Future<Quote> quote(TaskDraft draft);

  Future<void> create(TaskDraft draft);

  /// [text] is required for finishing and reporting.
  Future<void> act(String taskId, TaskAction action, {String? text});

  Future<void> rate(String taskId, int stars);

  Future<List<ChatMessage>> messages(String taskId);

  Future<void> sendMessage(String taskId, {String? text, Uint8List? photo});

  Future<List<Business>> businesses();

  Future<List<PlaceSuggestion>> searchPlaces(String query, String language);

  Future<PickedPlace> placeLocation(String placeId, String language);

  /// A chat photo's bytes.
  Future<Uint8List> image(String imageId);
}
