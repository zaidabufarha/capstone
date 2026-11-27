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
  // The server sets the real price (backend/src/validation.ts); keep in step.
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
  accepted,
  inProgress,
  awaitingConfirmation,
  completed,
  cancelled,
}

/// Who ended a task, when it was not the usual confirmation.
enum Closer { customer, admin }

/// Things a person can do to an existing task. The server enforces who may.
enum TaskAction {
  accept,
  decline,
  start,
  sendUpdate,
  finish,
  confirm,
  cancel,
  report,
}

/// A status change, or a tasker's progress message when [update] is set.
typedef StatusEntry = ({TaskStatus status, DateTime at, String? update});

class TaskRequest {
  const TaskRequest({
    required this.id,
    required this.category,
    required this.details,
    required this.preferredTime,
    required this.price,
    required this.status,
    required this.history,
    this.resultNote,
    this.hasTasker = false,
    this.reported = false,
    this.closedBy,
  });

  final String id;
  final TaskCategory category;
  final Map<TaskField, String> details;

  /// Null means as soon as possible.
  final DateTime? preferredTime;
  final int price;
  final TaskStatus status;
  final List<StatusEntry> history;

  /// What the tasker reports when finishing: receipt number, result, etc.
  final String? resultNote;
  final bool hasTasker;

  /// Whether the signed-in user already reported a problem with this task.
  final bool reported;

  /// Set when cancelled, or when an admin marked it completed.
  final Closer? closedBy;
}

/// Everything the signed-in user can see.
class TaskBoard {
  const TaskBoard({
    this.requests = const [],
    this.offers = const [],
    this.jobs = const [],
  });

  /// Tasks the user asked for.
  final List<TaskRequest> requests;

  /// Open tasks the user may accept.
  final List<TaskRequest> offers;

  /// Tasks the user accepted.
  final List<TaskRequest> jobs;
}
