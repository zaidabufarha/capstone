import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/failure.dart';
import '../../domain/task_repository.dart';
import '../../domain/task_request.dart';

sealed class TaskEvent {
  const TaskEvent();
}

final class TasksRefreshed extends TaskEvent {
  const TasksRefreshed();
}

/// Something the user did, which changes data on the server.
sealed class TaskCommand extends TaskEvent {
  const TaskCommand();
}

final class TaskCreated extends TaskCommand {
  const TaskCreated(this.draft);

  final TaskDraft draft;
}

final class TaskRated extends TaskCommand {
  const TaskRated(this.id, this.stars);

  final String id;
  final int stars;
}

final class TaskActed extends TaskCommand {
  const TaskActed(this.id, this.action, {this.text});

  final String id;
  final TaskAction action;
  final String? text;
}

class TaskState {
  const TaskState({
    this.board = const TaskBoard(),
    this.loaded = false,
    this.offline = false,
    this.busy = false,
    this.error,
  });

  final TaskBoard board;
  final bool loaded;

  /// The last refresh failed, so [board] may be out of date.
  final bool offline;

  /// A command is in flight. When it turns false, [error] says how it went.
  final bool busy;
  final String? error;

  TaskState copyWith({
    TaskBoard? board,
    bool? loaded,
    bool? offline,
    bool? busy,
    String? Function()? error,
  }) => TaskState(
    board: board ?? this.board,
    loaded: loaded ?? this.loaded,
    offline: offline ?? this.offline,
    busy: busy ?? this.busy,
    error: error == null ? this.error : error(),
  );
}

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  TaskBloc(this._repository) : super(const TaskState()) {
    on<TasksRefreshed>(_onRefreshed);
    on<TaskCommand>(_onCommand);
  }

  final TaskRepository _repository;
  var _refreshing = false;

  /// Bumped by commands so that older refresh results are thrown away.
  var _version = 0;

  Future<void> _onRefreshed(
    TasksRefreshed event,
    Emitter<TaskState> emit,
  ) async {
    // On a slow network, don't pile up a request every 5 seconds.
    if (_refreshing) return;
    _refreshing = true;
    final version = _version;
    try {
      final board = await _repository.fetchBoard();
      if (version == _version) {
        emit(state.copyWith(board: board, loaded: true, offline: false));
      }
    } on Failure {
      if (version == _version) emit(state.copyWith(offline: true));
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _onCommand(TaskCommand command, Emitter<TaskState> emit) async {
    // Ignores double taps.
    if (state.busy) return;
    _version++;
    emit(state.copyWith(busy: true, error: () => null));

    String? error;
    try {
      switch (command) {
        case TaskCreated(:final draft):
          await _repository.create(draft);
        case TaskRated(:final id, :final stars):
          await _repository.rate(id, stars);
        case TaskActed(:final id, :final action, :final text):
          await _repository.act(id, action, text: text);
      }
    } on Failure catch (failure) {
      error = failure.code;
    }

    // Refresh even after an error: "already taken" means our list is stale.
    TaskBoard? board;
    try {
      board = await _repository.fetchBoard();
    } on Failure {
      // The next refresh will catch up.
    }
    _version++;
    emit(
      state.copyWith(
        board: board,
        loaded: board != null ? true : null,
        offline: board == null,
        busy: false,
        error: () => error,
      ),
    );
  }
}
