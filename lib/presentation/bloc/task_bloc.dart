import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/task_repository.dart';
import '../../domain/task_request.dart';

sealed class TaskEvent {
  const TaskEvent();
}

final class TaskCreated extends TaskEvent {
  const TaskCreated(this.category, this.details, this.preferredTime);

  final TaskCategory category;
  final Map<TaskField, String> details;
  final DateTime? preferredTime;
}

final class TaskMoved extends TaskEvent {
  const TaskMoved(this.id, this.to, {this.note});

  final String id;
  final TaskStatus to;
  final String? note;
}

final class TaskUpdateSent extends TaskEvent {
  const TaskUpdateSent(this.id, this.text);

  final String id;
  final String text;
}

// shortcut: no loading or error state because the repository is in memory;
// add both along with the network repository.
class TaskBloc extends Bloc<TaskEvent, List<TaskRequest>> {
  TaskBloc(this._repository) : super(const []) {
    on<TaskCreated>(_onCreated);
    on<TaskMoved>(_onMoved);
    on<TaskUpdateSent>(_onUpdateSent);
  }

  final TaskRepository _repository;
  var _lastId = 0;

  Future<void> _onCreated(
    TaskCreated event,
    Emitter<List<TaskRequest>> emit,
  ) async {
    await _repository.save(
      TaskRequest.create(
        id: '${++_lastId}',
        category: event.category,
        details: event.details,
        preferredTime: event.preferredTime,
        now: DateTime.now(),
      ),
    );
    emit(await _repository.fetchAll());
  }

  Future<void> _onMoved(
    TaskMoved event,
    Emitter<List<TaskRequest>> emit,
  ) async {
    final task = await _find(event.id);
    // Ignores stale taps, such as accepting an offer that was just declined.
    if (task == null || !task.canMoveTo(event.to, note: event.note)) return;
    await _repository.save(
      task.moveTo(event.to, DateTime.now(), note: event.note),
    );
    emit(await _repository.fetchAll());
  }

  Future<void> _onUpdateSent(
    TaskUpdateSent event,
    Emitter<List<TaskRequest>> emit,
  ) async {
    final task = await _find(event.id);
    if (task == null || !task.canAddUpdate(event.text)) return;
    await _repository.save(task.addUpdate(event.text, DateTime.now()));
    emit(await _repository.fetchAll());
  }

  Future<TaskRequest?> _find(String id) async =>
      (await _repository.fetchAll()).where((t) => t.id == id).firstOrNull;
}
