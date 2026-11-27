import 'task_request.dart';

abstract interface class TaskRepository {
  Future<TaskBoard> fetchBoard();

  Future<void> create(
    TaskCategory category,
    Map<TaskField, String> details,
    DateTime? preferredTime,
  );

  /// [text] is required for updates, finishing and reporting.
  Future<void> act(String taskId, TaskAction action, {String? text});
}
