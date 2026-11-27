import 'admin_task.dart';

/// Who closed a report, and when.
typedef Resolution = ({Person by, DateTime at});

/// A complaint as an admin sees it, with the task it is about.
class Report {
  const Report({
    required this.id,
    required this.reason,
    required this.createdAt,
    required this.reporter,
    required this.reported,
    required this.task,
    this.resolution,
  });

  final String id;
  final String reason;
  final DateTime createdAt;
  final Person reporter;
  final Person reported;
  final AdminTask task;

  /// Null while the report is open.
  final Resolution? resolution;

  bool get isOpen => resolution == null;
}
