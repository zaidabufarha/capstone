import 'admin_task.dart';
import 'report.dart';
import 'tasker_application.dart';

abstract interface class AdminRepository {
  Future<List<Applicant>> pendingApplications();

  Future<void> decide(String userId, {required bool approve});

  /// Open reports first, then resolved ones, latest first.
  Future<List<Report>> reports();

  Future<void> resolve(String reportId);

  /// Every task, newest first.
  Future<List<AdminTask>> tasks();

  Future<void> cancelTask(String taskId);

  /// For finished work the customer never confirmed.
  Future<void> completeTask(String taskId);
}
