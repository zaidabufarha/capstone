enum Role { user, admin, partner }

enum TaskerStatus { notApplied, pending, approved, rejected }

class User {
  const User({
    required this.id,
    required this.name,
    required this.phone,
    this.role = Role.user,
    this.taskerStatus = TaskerStatus.notApplied,
  });

  final String id;
  final String name;
  final String phone;
  final Role role;
  final TaskerStatus taskerStatus;
}
