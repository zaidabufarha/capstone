import 'task_request.dart';

/// Someone as an admin sees them. [deleted] accounts keep their number only if
/// they ever shared an accepted task; otherwise [phone] is null.
typedef Person = ({String name, String? phone, bool deleted});

/// A task with the people involved.
class AdminTask {
  const AdminTask({
    required this.id,
    required this.category,
    required this.details,
    required this.status,
    required this.price,
    required this.preferredTime,
    required this.resultNote,
    required this.history,
    required this.customer,
    this.tasker,
    this.closedBy,
  });

  final String id;
  final TaskCategory category;
  final Map<TaskField, String> details;
  final TaskStatus status;
  final int price;
  final DateTime? preferredTime;
  final String? resultNote;
  final List<StatusEntry> history;
  final Person customer;
  final Person? tasker;

  /// Who cancelled it, or the admin who marked it completed.
  final Person? closedBy;

  bool get isActive =>
      status != TaskStatus.completed && status != TaskStatus.cancelled;
}
