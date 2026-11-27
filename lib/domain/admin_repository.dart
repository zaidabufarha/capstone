import 'report.dart';
import 'tasker_application.dart';

abstract interface class AdminRepository {
  Future<List<Applicant>> pendingApplications();

  Future<void> decide(String userId, {required bool approve});

  Future<List<Report>> openReports();

  Future<void> resolve(String reportId);
}
