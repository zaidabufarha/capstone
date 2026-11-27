import 'task_request.dart';

typedef Person = ({String name, String phone});

/// An open complaint as an admin sees it.
class Report {
  const Report({
    required this.id,
    required this.reason,
    required this.createdAt,
    required this.reporter,
    required this.reported,
    required this.category,
    required this.details,
    required this.taskStatus,
  });

  final String id;
  final String reason;
  final DateTime createdAt;
  final Person reporter;
  final Person reported;
  final TaskCategory category;
  final Map<TaskField, String> details;
  final TaskStatus taskStatus;
}
