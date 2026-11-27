import 'task_request.dart';

abstract interface class TaskRepository {
  /// Newest first.
  Future<List<TaskRequest>> fetchAll();

  /// Adds the task, or replaces the one with the same id.
  Future<void> save(TaskRequest task);
}
