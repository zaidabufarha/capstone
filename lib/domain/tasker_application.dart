import 'task_request.dart';

/// In Jordanian week order.
enum Weekday { sat, sun, mon, tue, wed, thu, fri }

class TaskerApplication {
  const TaskerApplication({
    required this.contactPhone,
    required this.days,
    required this.fromTime,
    required this.toTime,
    required this.categories,
    required this.areas,
    this.notes = '',
  });

  final String contactPhone;
  final Set<Weekday> days;

  /// 24-hour "HH:mm".
  final String fromTime;
  final String toTime;
  final Set<TaskCategory> categories;
  final String areas;
  final String notes;
}

/// A pending application as an admin sees it.
typedef Applicant = ({
  String userId,
  String name,
  String phone,
  TaskerApplication application,
});
