import 'package:capstone/domain/phone.dart';
import 'package:capstone/domain/task_request.dart';
import 'package:capstone/domain/user.dart';
import 'package:capstone/presentation/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  test('Jordanian mobile numbers', () {
    for (final valid in ['0791234567', '+962 79 123 4567', '٠٧٩١٢٣٤٥٦٧']) {
      expect(normalizeJordanPhone(valid), '+962791234567', reason: valid);
    }
    for (final invalid in ['0761234567', '079123456', '061234567', '']) {
      expect(normalizeJordanPhone(invalid), isNull, reason: invalid);
    }
  });

  Future<void> start(
    WidgetTester tester, {
    required FakeAuth auth,
    FakeTasks? tasks,
    FakeAdmin? admin,
    FakePush? push,
  }) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      App(
        auth: auth,
        tasks: tasks ?? FakeTasks(),
        admin: admin ?? FakeAdmin(),
        language: 'en',
        pickPhoto: ({required camera}) async => pixel,
        push: push,
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Removes the app so the 5-second polling timer is cancelled.
  Future<void> stop(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    // Prefer a button: a screen title can carry the same words.
    final button = find.ancestor(
      of: find.text(text),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    final finder = button.evaluate().isEmpty
        ? find.text(text).last
        : button.last;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Lets a snack bar time out, so it no longer covers bottom buttons.
  Future<void> waitOutMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('sign up, request a task, apply, log out', (tester) async {
    final auth = FakeAuth();
    final tasks = FakeTasks();
    await start(tester, auth: auth, tasks: tasks);

    await tap(tester, 'Create account');
    await tester.enterText(field('Full name'), 'Sara');
    await tester.enterText(field('Mobile number'), '0612345');
    await tester.enterText(field('Password'), 'short');
    await tap(tester, 'Send code');
    expect(find.textContaining('Enter a Jordanian'), findsOneWidget);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    await tester.enterText(field('Mobile number'), '0791234567');
    await tester.enterText(field('Password'), 'password123');
    await tap(tester, 'Send code');
    await tester.enterText(field('Verification code'), '000000');
    await tap(tester, 'Create account');
    expect(find.text('That code is not correct'), findsOneWidget);
    await tester.enterText(field('Verification code'), '123456');
    await tap(tester, 'Create account');
    expect(auth.user!.phone, '+962791234567');
    expect(find.text('What do you need done?'), findsOneWidget);

    await tap(tester, 'Find an item');
    for (final key in [TaskField.item, TaskField.ifUnavailable]) {
      await tester.enterText(find.byKey(ValueKey(key)), key.name);
    }
    // Only listed shops are accepted.
    await tester.enterText(field('Shop or place'), 'Somewhere');
    await tap(tester, 'Review request');
    expect(find.text('Choose a shop from the list'), findsOneWidget);
    await tester.enterText(field('Shop or place'), 'carr');
    await tester.pumpAndSettle();
    await tap(tester, 'Carrefour, City Mall');
    await tap(tester, 'Review request');
    expect(find.text('JOD 4'), findsOneWidget);
    // A failed send keeps the review screen open.
    tasks.failWith = 'NETWORK';
    await tap(tester, 'Pay and send request');
    expect(find.text('Review and pay'), findsOneWidget);
    expect(tasks.created, isEmpty);
    await tap(tester, 'Pay and send request');
    expect(tasks.created.single.business, carrefour);
    expect(find.text('What do you need done?'), findsOneWidget);
    await waitOutMessage(tester);

    await tap(tester, 'Work');
    await tap(tester, 'Become a tasker');
    await tap(tester, 'Sun');
    await tap(tester, 'Repair drop-off');
    await tap(tester, 'Send application');
    expect(find.text('Set a home area or turn on follow me'), findsOneWidget);
    await tap(tester, 'Follow me');
    await tap(tester, 'Send application');
    expect(find.text('Add all three ID photos'), findsOneWidget);
    for (final side in ['ID front', 'ID back', 'Selfie with ID']) {
      await tap(tester, side);
      await tap(tester, 'Take a photo');
    }
    await tap(tester, 'Send application');
    expect(find.textContaining('under review'), findsOneWidget);
    expect(auth.applied!.followMe, isTrue);
    expect(auth.photos, isNotNull);

    await tap(tester, 'Settings');
    await tap(tester, 'العربية');
    expect(
      Directionality.of(tester.element(find.text('تغيير كلمة المرور'))),
      TextDirection.rtl,
    );
    await tap(tester, 'تسجيل الخروج');
    expect(auth.loggedOut, isTrue);
    expect(find.text('إنشاء حساب'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });

  testWidgets('tasker accepts, chats and finishes', (tester) async {
    final auth = FakeAuth(
      const User(
        id: '1',
        name: 'Sara',
        phone: '+962791234567',
        taskerStatus: TaskerStatus.approved,
      ),
    );
    final tasks = FakeTasks();
    await start(tester, auth: auth, tasks: tasks);

    await tap(tester, 'Work');
    await tap(tester, 'Find an item');
    await tap(tester, 'Accept');
    await tap(tester, 'Start task');

    await tap(tester, 'Chat');
    await tester.enterText(find.byType(TextField), 'At the shop');
    tasks.failWith = 'NETWORK';
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    // Not sent, so the text stays.
    expect(find.text('At the shop'), findsOneWidget);
    expect(tasks.chat, isEmpty);
    await waitOutMessage(tester);
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(tasks.chat.single.text, 'At the shop');
    expect(find.widgetWithText(Container, 'At the shop'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Receipt 17');
    await tap(tester, 'Mark as done');
    expect(find.text('Waiting for the customer to confirm.'), findsOneWidget);

    // The server rejecting the session returns to login, closing this screen.
    auth.expired.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Log in'), findsOneWidget);
    await stop(tester);
  });

  const admin = User(
    id: '9',
    name: 'Admin',
    phone: '+962790000000',
    role: Role.admin,
  );

  testWidgets('admin still sees how to reach a deleted account', (
    tester,
  ) async {
    await start(
      tester,
      auth: FakeAuth(admin),
      admin: FakeAdmin(
        reporter: (
          name: 'Cara',
          phone: '+962770000000',
          deleted: true,
          rating: null,
        ),
      ),
    );
    await tap(tester, 'Reports');
    expect(find.textContaining('+962770000000'), findsOneWidget);
    expect(find.textContaining('Deleted account'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });

  testWidgets('an erased account shows no placeholder data', (tester) async {
    await start(
      tester,
      auth: FakeAuth(admin),
      admin: FakeAdmin(
        reporter: (
          name: 'Deleted user',
          phone: null,
          deleted: true,
          rating: null,
        ),
      ),
    );
    await tap(tester, 'Reports');
    expect(find.text('Deleted account'), findsOneWidget);
    expect(find.textContaining('Deleted user'), findsNothing);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });

  testWidgets('admin completes a job only after confirming', (tester) async {
    final jobs = FakeAdmin();
    await start(tester, auth: FakeAuth(admin), admin: jobs);
    await tap(tester, 'Jobs');
    await tap(tester, 'Find an item');
    await tap(tester, 'Mark as completed');
    await tap(tester, 'Go back');
    expect(jobs.jobStatus, TaskStatus.awaitingConfirmation);
    await tap(tester, 'Mark as completed');
    await tap(tester, 'Mark as completed');
    expect(jobs.jobStatus, TaskStatus.completed);
    expect(find.text('Marked completed by'), findsOneWidget);
    expect(find.text('Cancel task'), findsNothing);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });

  testWidgets('admin cancels a job', (tester) async {
    final jobs = FakeAdmin();
    await start(tester, auth: FakeAuth(admin), admin: jobs);
    await tap(tester, 'Jobs');
    await tap(tester, 'Find an item');
    await tap(tester, 'Cancel task');
    await tap(tester, 'Cancel task');
    expect(jobs.jobStatus, TaskStatus.cancelled);
    expect(find.text('Cancelled by'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });

  testWidgets('customer cancels a request before work starts', (tester) async {
    final tasks = FakeTasks()..mine = TaskStatus.accepted;
    await start(tester, auth: FakeAuth(sara), tasks: tasks);
    await tester.scrollUntilVisible(find.text('Carrefour, City Mall'), 200);
    await tap(tester, 'Carrefour, City Mall');
    await tap(tester, 'Cancel request');
    await tap(tester, 'Go back');
    expect(tasks.mine, TaskStatus.accepted);
    await tap(tester, 'Cancel request');
    await tap(tester, 'Cancel task');
    expect(find.text('You cancelled this task.'), findsOneWidget);
    expect(find.text('Cancel request'), findsNothing);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });

  testWidgets('admin approves an applicant and resolves a report', (
    tester,
  ) async {
    final admin = FakeAdmin();
    await start(
      tester,
      auth: FakeAuth(
        const User(
          id: '9',
          name: 'Admin',
          phone: '+962790000000',
          role: Role.admin,
        ),
      ),
      admin: admin,
    );

    expect(find.text('Omar'), findsOneWidget);
    await tap(tester, 'Approve');
    expect(find.text('No applications waiting.'), findsOneWidget);
    await tap(tester, 'Reports');
    expect(find.text('Resolved problems'), findsNothing);
    await tap(tester, 'Details');
    expect(find.text('Charger'), findsOneWidget);
    expect(find.textContaining('★ 4.6 (8)'), findsWidgets);
    await tap(tester, 'Mark as resolved');
    // Stays open on the same report, now showing who resolved it.
    expect(find.text('Resolved by'), findsOneWidget);
    expect(find.text('Mark as resolved'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('No open reports.'), findsOneWidget);
    expect(find.text('Resolved problems'), findsOneWidget);
    // Minimised until pressed.
    expect(find.text('Resolved by'), findsNothing);
    await tap(tester, 'Never showed up');
    expect(find.text('Resolved by'), findsOneWidget);
    expect(find.text('Charger'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });

  const tasker = User(
    id: '1',
    name: 'Sara',
    phone: '+962791234567',
    taskerStatus: TaskerStatus.approved,
  );

  testWidgets('a new offer in working hours takes over the screen', (
    tester,
  ) async {
    // Offers waiting at sign-in only show in the list.
    final tasks = FakeTasks()..alert = true;
    await start(tester, auth: FakeAuth(tasker), tasks: tasks);
    expect(find.text('Accept'), findsNothing);

    // Outside working hours: no takeover.
    tasks
      ..offerId = 't2'
      ..alert = false;
    await waitOutMessage(tester);
    expect(find.text('Accept'), findsNothing);

    tasks
      ..offerId = 't3'
      ..alert = true;
    await waitOutMessage(tester);
    expect(find.text('Accept'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('customer rates a completed task, or skips', (tester) async {
    final tasks = FakeTasks()..mine = TaskStatus.completed;
    await start(tester, auth: FakeAuth(sara), tasks: tasks);
    await tester.scrollUntilVisible(find.text('Carrefour, City Mall'), 200);
    await tap(tester, 'Carrefour, City Mall');
    expect(find.text('How did it go?'), findsOneWidget);
    await tap(tester, 'Skip');
    expect(find.text('How did it go?'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap(tester, 'Carrefour, City Mall');
    await tester.tap(find.byTooltip('4 stars'));
    await tester.pumpAndSettle();
    // Nothing is sent until submitted, so a mis-tap can be fixed.
    expect(tasks.stars, isNull);
    await tester.tap(find.byTooltip('5 stars'));
    await tap(tester, 'Submit');
    expect(tasks.stars, 5);
    expect(find.text('Your rating'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });

  testWidgets('admin reads a job chat', (tester) async {
    await start(tester, auth: FakeAuth(admin));
    await tap(tester, 'Jobs');
    await tap(tester, 'Find an item');
    await tap(tester, 'Chat');
    expect(find.text('Hi'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('This chat is closed.'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('pushes show in the app, except for the open chat', (
    tester,
  ) async {
    final push = FakePush();
    final tasks = FakeTasks()..offer = TaskStatus.accepted;
    await start(tester, auth: FakeAuth(tasker), tasks: tasks, push: push);
    const message = (
      kind: 'message',
      title: 'New message',
      body: 'Where are you?',
      taskId: 't1',
    );
    push.arrive.add(message);
    await tester.pumpAndSettle();
    expect(find.textContaining('Where are you?'), findsOneWidget);
    await waitOutMessage(tester);

    await tap(tester, 'Work');
    await tap(tester, 'Find an item');
    await tap(tester, 'Chat');
    push.arrive.add(message);
    await tester.pumpAndSettle();
    expect(find.textContaining('Where are you?'), findsNothing);
    await stop(tester);
  });
}
