import '../domain/task_repository.dart';
import '../domain/task_request.dart';

// shortcut: data lives in RAM and resets on restart; replace with an HTTP
// implementation when the Node.js backend exists.
class InMemoryTaskRepository implements TaskRepository {
  final _tasks = <String, TaskRequest>{};

  @override
  Future<List<TaskRequest>> fetchAll() async =>
      _tasks.values.toList().reversed.toList();

  @override
  Future<void> save(TaskRequest task) async => _tasks[task.id] = task;
}
