import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/admin_repository.dart';
import '../../domain/failure.dart';
import '../../domain/report.dart';
import '../../domain/tasker_application.dart';

class AdminState {
  const AdminState({
    this.applicants = const [],
    this.reports = const [],
    this.loaded = false,
    this.offline = false,
    this.busy = false,
  });

  final List<Applicant> applicants;
  final List<Report> reports;
  final bool loaded;
  final bool offline;
  final bool busy;
}

class AdminCubit extends Cubit<AdminState> {
  AdminCubit(this._repository) : super(const AdminState());

  final AdminRepository _repository;
  var _latest = 0;

  Future<void> refresh() async {
    final request = ++_latest;
    try {
      final applicants = await _repository.pendingApplications();
      final reports = await _repository.openReports();
      if (isClosed || request != _latest) return;
      emit(
        AdminState(
          applicants: applicants,
          reports: reports,
          loaded: true,
          busy: state.busy,
        ),
      );
    } on Failure {
      if (isClosed || request != _latest) return;
      _emit(offline: true);
    }
  }

  /// Each returns null on success, otherwise the error code to show.
  Future<String?> decide(String userId, {required bool approve}) =>
      _command(() => _repository.decide(userId, approve: approve));

  Future<String?> resolve(String reportId) =>
      _command(() => _repository.resolve(reportId));

  Future<String?> _command(Future<void> Function() action) async {
    if (state.busy) return null;
    _emit(busy: true);
    String? error;
    try {
      await action();
    } on Failure catch (failure) {
      error = failure.code;
    }
    await refresh();
    if (!isClosed) _emit(busy: false);
    return error;
  }

  void _emit({bool? offline, bool? busy}) => emit(
    AdminState(
      applicants: state.applicants,
      reports: state.reports,
      loaded: state.loaded,
      offline: offline ?? state.offline,
      busy: busy ?? state.busy,
    ),
  );
}
