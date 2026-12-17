import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:capstone/domain/admin_repository.dart';
import 'package:capstone/domain/admin_task.dart';
import 'package:capstone/domain/auth_repository.dart';
import 'package:capstone/domain/chat.dart';
import 'package:capstone/domain/device.dart';
import 'package:capstone/domain/failure.dart';
import 'package:capstone/domain/place.dart';
import 'package:capstone/domain/rating.dart';
import 'package:capstone/domain/report.dart';
import 'package:capstone/domain/task_repository.dart';
import 'package:capstone/domain/task_request.dart';
import 'package:capstone/domain/tasker_application.dart';
import 'package:capstone/domain/user.dart';

/// A real 1×1 PNG, so image widgets can decode it.
final pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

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

  TaskerApplication? applied;
  IdPhotos? photos;

  @override
  Future<User> applyAsTasker(
    TaskerApplication application,
    IdPhotos photos,
  ) async {
    applied = application;
    this.photos = photos;
    return user = User(
      id: user!.id,
      name: user!.name,
      phone: user!.phone,
      taskerStatus: TaskerStatus.pending,
      work: application,
    );
  }

  @override
  Future<User> updateWork(TaskerApplication work) async => user = User(
    id: user!.id,
    name: user!.name,
    phone: user!.phone,
    taskerStatus: user!.taskerStatus,
    work: work,
  );

  @override
  Future<void> sendLocation(GeoPoint point) async {}

  @override
  Future<void> registerDevice(String address, String language) async {}
}

const carrefour = Business(
  id: 'carrefour-city-mall',
  categories: {TaskCategory.findItem},
  name: 'Carrefour',
  nameAr: 'كارفور',
  branch: 'City Mall',
  branchAr: 'سيتي مول',
  location: (lat: 31.97722, lng: 35.8375),
);

TaskRequest fakeTask(
  TaskStatus status, {
  String id = 't1',
  bool alert = false,
  int? myRating,
}) => TaskRequest(
  id: id,
  category: TaskCategory.findItem,
  details: const {TaskField.item: 'Charger'},
  business: carrefour,
  preferredTime: null,
  price: 4000,
  status: status,
  hasTasker: status != TaskStatus.offered,
  closedBy: status == TaskStatus.cancelled ? Closer.customer : null,
  alert: alert,
  myRating: myRating,
  history: [(status: TaskStatus.offered, at: DateTime(2026))],
);

/// One offer that moves through the tasker's side. The server owns the real
/// rules, which are tested in backend/test.
class FakeTasks implements TaskRepository {
  TaskStatus? offer = TaskStatus.offered;

  /// The signed-in user's own request, when a test needs one.
  TaskStatus? mine;
  final created = <TaskDraft>[];
  final chat = <ChatMessage>[];
  int? stars;

  /// Offers inside working hours take over the screen.
  var alert = false;
  var offerId = 't1';

  /// When set, the next command fails with this code.
  String? failWith;

  @override
  Future<TaskBoard> fetchBoard() async => TaskBoard(
    requests: [if (mine case final status?) fakeTask(status, myRating: stars)],
    offers: [
      if (offer == TaskStatus.offered)
        fakeTask(offer!, id: offerId, alert: alert),
    ],
    jobs: [
      if (offer != null && offer != TaskStatus.offered)
        fakeTask(offer!, id: offerId),
    ],
  );

  void _maybeFail() {
    if (failWith case final code?) {
      failWith = null;
      throw Failure(code);
    }
  }

  @override
  Future<Quote> quote(TaskDraft draft) async => (price: 4000, tripKm: null);

  @override
  Future<void> create(TaskDraft draft) async {
    _maybeFail();
    created.add(draft);
  }

  @override
  Future<void> rate(String taskId, int stars) async => this.stars = stars;

  @override
  Future<List<ChatMessage>> messages(String taskId) async => [...chat];

  @override
  Future<void> sendMessage(
    String taskId, {
    String? text,
    Uint8List? photo,
  }) async {
    _maybeFail();
    chat.add(
      ChatMessage(id: chat.length, mine: true, at: DateTime(2026), text: text),
    );
  }

  @override
  Future<List<Business>> businesses() async => [carrefour];

  @override
  Future<List<PlaceSuggestion>> searchPlaces(String q, String lang) async => [];

  @override
  Future<PickedPlace> placeLocation(String id, String lang) async =>
      throw const Failure('MAPS_NOT_CONFIGURED');

  @override
  Future<Uint8List> image(String imageId) async => pixel;

  @override
  Future<void> act(String taskId, TaskAction action, {String? text}) async {
    _maybeFail();
    switch (action) {
      case TaskAction.accept:
        offer = TaskStatus.accepted;
      case TaskAction.start:
        offer = TaskStatus.inProgress;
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
    this.reporter = (
      name: 'Sara',
      phone: '+962791234567',
      deleted: false,
      rating: null,
    ),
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
        radiusKm: 10,
        followMe: true,
      ),
      photoIds: (front: 'f', back: 'b', selfie: 's'),
      rating: noRatings,
    ),
  ];

  @override
  Future<List<Applicant>> pendingApplications() async => [...applicants];

  @override
  Future<void> decide(String userId, {required bool approve}) async =>
      applicants.clear();

  var _resolved = false;
  var jobStatus = TaskStatus.awaitingConfirmation;

  static const Person _admin = (
    name: 'Admin',
    phone: '+962790000000',
    deleted: false,
    rating: null,
  );
  static const Person _omar = (
    name: 'Omar',
    phone: '+962781111111',
    deleted: false,
    rating: (score: 4.6, count: 8),
  );

  AdminTask get _job => AdminTask(
    id: 't1',
    category: TaskCategory.findItem,
    details: const {TaskField.item: 'Charger'},
    business: carrefour,
    status: jobStatus,
    price: 4000,
    preferredTime: null,
    resultNote: null,
    history: [(status: TaskStatus.inProgress, at: DateTime(2026))],
    customer: reporter,
    tasker: _omar,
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
      reported: _omar,
      task: _job,
      resolution: _resolved ? (by: _admin, at: DateTime(2026)) : null,
    ),
  ];

  @override
  Future<void> resolve(String reportId) async => _resolved = true;

  @override
  Future<List<ChatMessage>> messages(String taskId) async => [
    ChatMessage(id: 1, mine: true, at: DateTime(2026), text: 'Hi'),
  ];

  @override
  Future<Uint8List> image(String imageId) async => pixel;
}

class FakePush implements PushNotifications {
  final arrive = StreamController<PushMessage>.broadcast();

  @override
  Future<void> start(void Function(String address) onAddress) async =>
      onAddress('fid');

  @override
  Stream<String> get opened => const Stream.empty();

  @override
  Stream<PushMessage> get received => arrive.stream;
}
