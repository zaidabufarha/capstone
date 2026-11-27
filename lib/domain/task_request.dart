enum TaskField {
  title,
  place,
  item,
  replacement,
  problem,
  instructions,
  outcome,
  ifUnavailable,
  pickupAddress,
  notes;

  bool get isRequired => this != notes;
}

enum TaskCategory {
  // Prices are placeholders in whole Jordanian dinars.
  exchange(5, [
    TaskField.place,
    TaskField.item,
    TaskField.replacement,
    TaskField.ifUnavailable,
    TaskField.pickupAddress,
    TaskField.notes,
  ]),
  repair(6, [
    TaskField.place,
    TaskField.item,
    TaskField.problem,
    TaskField.pickupAddress,
    TaskField.notes,
  ]),
  findItem(4, [
    TaskField.place,
    TaskField.item,
    TaskField.ifUnavailable,
    TaskField.notes,
  ]),
  custom(7, [
    TaskField.title,
    TaskField.place,
    TaskField.instructions,
    TaskField.outcome,
    TaskField.notes,
  ]);

  const TaskCategory(this.basePrice, this.fields);

  final int basePrice;
  final List<TaskField> fields;
}

enum TaskStatus {
  offered,
  declined,
  accepted,
  inProgress,
  awaitingConfirmation,
  completed;

  Set<TaskStatus> get next => switch (this) {
    offered => {accepted, declined},
    declined => {offered},
    accepted => {inProgress},
    inProgress => {awaitingConfirmation},
    awaitingConfirmation => {completed},
    completed => {},
  };
}

/// A status change, or a tasker's progress message when [update] is set.
typedef StatusEntry = ({TaskStatus status, DateTime at, String? update});

class TaskRequest {
  const TaskRequest._({
    required this.id,
    required this.category,
    required this.details,
    required this.preferredTime,
    required this.price,
    required this.history,
    this.resultNote,
  });

  factory TaskRequest.create({
    required String id,
    required TaskCategory category,
    required Map<TaskField, String> details,
    required DateTime now,
    DateTime? preferredTime,
  }) {
    final clean = <TaskField, String>{};
    for (final field in category.fields) {
      final value = details[field]?.trim() ?? '';
      if (value.isNotEmpty) {
        clean[field] = value;
      } else if (field.isRequired) {
        throw ArgumentError('Missing required field: ${field.name}');
      }
    }
    return TaskRequest._(
      id: id,
      category: category,
      details: Map.unmodifiable(clean),
      preferredTime: preferredTime,
      price: category.basePrice,
      history: List.unmodifiable([
        (status: TaskStatus.offered, at: now, update: null),
      ]),
    );
  }

  final String id;
  final TaskCategory category;
  final Map<TaskField, String> details;

  /// Null means as soon as possible.
  final DateTime? preferredTime;
  final int price;
  final List<StatusEntry> history;

  /// What the tasker reports when finishing: receipt number, result, etc.
  final String? resultNote;

  TaskStatus get status => history.last.status;

  bool canMoveTo(TaskStatus to, {String? note}) =>
      status.next.contains(to) &&
      (to != TaskStatus.awaitingConfirmation ||
          (note?.trim().isNotEmpty ?? false));

  TaskRequest moveTo(TaskStatus to, DateTime now, {String? note}) {
    if (!canMoveTo(to, note: note)) {
      throw StateError('Cannot move from ${status.name} to ${to.name}');
    }
    return _append((
      status: to,
      at: now,
      update: null,
    ), to == TaskStatus.awaitingConfirmation ? note!.trim() : resultNote);
  }

  bool canAddUpdate(String text) =>
      status == TaskStatus.inProgress && text.trim().isNotEmpty;

  TaskRequest addUpdate(String text, DateTime now) {
    if (!canAddUpdate(text)) {
      throw StateError('Cannot add an update while ${status.name}');
    }
    return _append((status: status, at: now, update: text.trim()), resultNote);
  }

  TaskRequest _append(StatusEntry entry, String? resultNote) => TaskRequest._(
    id: id,
    category: category,
    details: details,
    preferredTime: preferredTime,
    price: price,
    history: List.unmodifiable([...history, entry]),
    resultNote: resultNote,
  );
}
