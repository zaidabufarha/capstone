import 'place.dart';
import 'rating.dart';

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

/// The server sets prices (backend/src/validation.ts) and quotes them first.
enum TaskCategory {
  exchange(hasPickup: true, [
    TaskField.item,
    TaskField.replacement,
    TaskField.ifUnavailable,
    TaskField.pickupAddress,
    TaskField.notes,
  ]),
  repair(hasPickup: true, [
    TaskField.item,
    TaskField.problem,
    TaskField.pickupAddress,
    TaskField.notes,
  ]),
  findItem(hasPickup: false, [
    TaskField.item,
    TaskField.ifUnavailable,
    TaskField.notes,
  ]),
  custom(hasPickup: false, [
    TaskField.title,
    TaskField.place,
    TaskField.instructions,
    TaskField.outcome,
    TaskField.notes,
  ]);

  const TaskCategory(this.fields, {required this.hasPickup});

  final List<TaskField> fields;

  /// A pin on the map that the tasker starts from and returns to.
  final bool hasPickup;

  /// Every category but custom picks a partner shop from a list.
  bool get hasBusiness => this != custom;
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
enum TaskAction { accept, decline, start, finish, confirm, cancel, report }

typedef StatusEntry = ({TaskStatus status, DateTime at});

/// What the customer fills in before the price is quoted.
class TaskDraft {
  const TaskDraft({
    required this.category,
    required this.details,
    this.preferredTime,
    this.business,
    this.pickup,
  });

  final TaskCategory category;
  final Map<TaskField, String> details;

  /// Null means as soon as possible.
  final DateTime? preferredTime;
  final Business? business;
  final GeoPoint? pickup;
}

typedef Quote = ({int price, double? tripKm});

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
    this.business,
    this.pickup,
    this.tripKm,
    this.distanceKm,
    this.alert = false,
    this.myRating,
    this.otherRating,
    this.taskerLocation,
  });

  final String id;
  final TaskCategory category;
  final Map<TaskField, String> details;

  /// Null means as soon as possible.
  final DateTime? preferredTime;

  /// In fils: 1 JD is 1000.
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
  final Business? business;
  final GeoPoint? pickup;

  /// Pickup to shop and back, which the price is based on.
  final double? tripKm;

  /// On offers: how far the task is from the tasker's home or position.
  final double? distanceKm;

  /// On offers: within the tasker's working hours, so worth interrupting for.
  final bool alert;

  /// Stars the signed-in user gave the other side, once completed.
  final int? myRating;

  /// The other side's score in the role they play here.
  final RatingSummary? otherRating;

  /// Shown to the customer while the tasker is on the job.
  final ({GeoPoint point, DateTime at})? taskerLocation;

  /// Chat is open from acceptance until the task ends.
  bool get chatOpen =>
      status == TaskStatus.accepted ||
      status == TaskStatus.inProgress ||
      status == TaskStatus.awaitingConfirmation;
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

  /// Open tasks the user may accept, nearest first.
  final List<TaskRequest> offers;

  /// Tasks the user accepted.
  final List<TaskRequest> jobs;
}
