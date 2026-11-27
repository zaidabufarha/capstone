import 'dart:async';

import 'package:capstone/domain/admin_repository.dart';
import 'package:capstone/domain/admin_task.dart';
import 'package:capstone/domain/auth_repository.dart';
import 'package:capstone/domain/failure.dart';
import 'package:capstone/domain/report.dart';
import 'package:capstone/domain/task_repository.dart';
import 'package:capstone/domain/task_request.dart';
import 'package:capstone/domain/tasker_application.dart';
import 'package:capstone/domain/user.dart';

const sara = User(id: '1', name: 'Sara', phone: '+962791234567');

class FakeAuth implements AuthRepository {
  FakeAuth([this.user]);

  User? user;
  final expired = StreamController<void>.broadcast();
  var loggedOut = false;

  @override
  Stream<void> get sessionExpired => expired.stream;

  @override
  Future<User?> restore() async => user;

  @override
  Future<void> requestOtp(String phone) async {}

  @override
  Future<User> register({
    required String name,
    required String phone,
    required String password,
    required String otp,
  }) async {
    if (otp != '123456') throw const Failure('WRONG_OTP');
    return user = User(id: '1', name: name, phone: phone);
  }

  @override
  Future<User> login(String phone, String password) async =>
      throw const Failure('WRONG_LOGIN');

  @override
  Future<void> logout() async => loggedOut = true;

  @override
  Future<User> fetchMe() async => user!;

  @override
  Future<User> updateName(String name) async =>
      user = User(id: user!.id, name: name, phone: user!.phone);

  @override
  Future<void> changePassword(String current, String next) async {}

  @override
  Future<void> deleteAccount(String password) async {}

  @override
  Future<User> applyAsTasker(TaskerApplication application) async =>
      user = User(
        id: user!.id,
        name: user!.name,
        phone: user!.phone,
        taskerStatus: TaskerStatus.pending,
      );
}

TaskRequest fakeTask(TaskStatus status, {List<String> updates = const []}) =>
    TaskRequest(
      id: 't1',
      category: TaskCategory.findItem,
      details: const {TaskField.place: 'Mall', TaskField.item: 'Charger'},
      preferredTime: null,
      price: 4,
      status: status,
      hasTasker: status != TaskStatus.offered,
      closedBy: status == TaskStatus.cancelled ? Closer.customer : null,
      history: [
        (status: TaskStatus.offered, at: DateTime(2026), update: null),
        for (final text in updates)
          (status: status, at: DateTime(2026), update: text),
      ],
    );

/// One offer that moves through the tasker's side. The server owns the real
/// rules, which are tested in backend/test.
class FakeTasks implements TaskRepository {
  TaskStatus? offer = TaskStatus.offered;

  /// The signed-in user's own request, when a test needs one.
  TaskStatus? mine;
  final updates = <String>[];
  final created = <TaskCategory>[];

  /// When set, the next command fails with this code.
  String? failWith;

  @override
  Future<TaskBoard> fetchBoard() async => TaskBoard(
    requests: [if (mine case final status?) fakeTask(status)],
    offers: [if (offer == TaskStatus.offered) fakeTask(offer!)],
    jobs: [
      if (offer != null && offer != TaskStatus.offered)
        fakeTask(offer!, updates: updates),
    ],
  );

  void _maybeFail() {
    if (failWith case final code?) {
      failWith = null;
      throw Failure(code);
    }
  }

  @override
  Future<void> create(
    TaskCategory category,
    Map<TaskField, String> details,
    DateTime? preferredTime,
  ) async {
    _maybeFail();
    created.add(category);
  }

  @override
  Future<void> act(String taskId, TaskAction action, {String? text}) async {
    _maybeFail();
    switch (action) {
      case TaskAction.accept:
        offer = TaskStatus.accepted;
      case TaskAction.start:
        offer = TaskStatus.inProgress;
      case TaskAction.sendUpdate:
        updates.add(text!);
      case TaskAction.finish:
        offer = TaskStatus.awaitingConfirmation;
      case TaskAction.cancel:
        mine = TaskStatus.cancelled;
      case TaskAction.decline:
        offer = null;
      case TaskAction.confirm || TaskAction.report:
    }
  }
}

class FakeAdmin implements AdminRepository {
  FakeAdmin({
    this.reporter = (name: 'Sara', phone: '+962791234567', deleted: false),
  });

  final Person reporter;

  final applicants = <Applicant>[
    (
      userId: '2',
      name: 'Omar',
      phone: '+962781111111',
      application: const TaskerApplication(
        contactPhone: '+962781111111',
        days: {Weekday.sun},
        fromTime: '09:00',
        toTime: '17:00',
        categories: {TaskCategory.repair},
        areas: 'Abdoun',
      ),
    ),
  ];

  @override
  Future<List<Applicant>> pendingApplications() async => [...applicants];

  @override
  Future<void> decide(String userId, {required bool approve}) async =>
      applicants.clear();

  var _resolved = false;
  var jobStatus = TaskStatus.awaitingConfirmation;

  static const _admin = (name: 'Admin', phone: '+962790000000', deleted: false);

  AdminTask get _job => AdminTask(
    id: 't1',
    category: TaskCategory.findItem,
    details: const {TaskField.place: 'Mall', TaskField.item: 'Charger'},
    status: jobStatus,
    price: 4,
    preferredTime: null,
    resultNote: null,
    history: [
      (status: TaskStatus.inProgress, at: DateTime(2026), update: 'Leaving'),
    ],
    customer: reporter,
    tasker: (name: 'Omar', phone: '+962781111111', deleted: false),
    closedBy: jobStatus == TaskStatus.awaitingConfirmation ? null : _admin,
  );

  @override
  Future<List<AdminTask>> tasks() async => [_job];

  @override
  Future<void> cancelTask(String taskId) async =>
      jobStatus = TaskStatus.cancelled;

  @override
  Future<void> completeTask(String taskId) async =>
      jobStatus = TaskStatus.completed;

  @override
  Future<List<Report>> reports() async => [
    Report(
      id: 'r1',
      reason: 'Never showed up',
      createdAt: DateTime(2026),
      reporter: reporter,
      reported: (name: 'Omar', phone: '+962781111111', deleted: false),
      task: _job,
      resolution: _resolved ? (by: _admin, at: DateTime(2026)) : null,
    ),
  ];

  @override
  Future<void> resolve(String reportId) async => _resolved = true;
}
