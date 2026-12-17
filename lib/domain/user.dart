import 'rating.dart';
import 'tasker_application.dart';

enum Role { user, admin, partner }

enum TaskerStatus { notApplied, pending, approved, rejected }

class User {
  const User({
    required this.id,
    required this.name,
    required this.phone,
    this.role = Role.user,
    this.taskerStatus = TaskerStatus.notApplied,
    this.ratings = (asCustomer: noRatings, asTasker: noRatings),
    this.work,
  });

  final String id;
  final String name;
  final String phone;
  final Role role;
  final TaskerStatus taskerStatus;
  final UserRatings ratings;

  /// Their tasker application or, once approved, their work settings.
  final TaskerApplication? work;
}
