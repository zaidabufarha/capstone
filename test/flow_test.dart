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
    for (final key in [
      TaskField.place,
      TaskField.item,
      TaskField.ifUnavailable,
    ]) {
      await tester.enterText(find.byKey(ValueKey(key)), key.name);
    }
    await tap(tester, 'Review request');
    // A failed send keeps the review screen open.
    tasks.failWith = 'NETWORK';
    await tap(tester, 'Pay and send request');
    expect(find.text('Review and pay'), findsOneWidget);
    expect(tasks.created, isEmpty);
    await tap(tester, 'Pay and send request');
    expect(tasks.created, [TaskCategory.findItem]);
    expect(find.text('What do you need done?'), findsOneWidget);

    await tap(tester, 'Work');
    await tap(tester, 'Become a tasker');
    await tap(tester, 'Sun');
    await tap(tester, 'Repair drop-off');
    await tester.enterText(field('Areas you can cover'), 'Abdoun');
    await tap(tester, 'Send application');
    expect(find.textContaining('under review'), findsOneWidget);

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

  testWidgets('tasker accepts, sends an update and finishes', (tester) async {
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

    await tester.enterText(find.byType(TextFormField), 'At the shop');
    tasks.failWith = 'NETWORK';
    await tap(tester, 'Send update');
    // Not sent, so the text stays.
    expect(find.text('At the shop'), findsOneWidget);
    expect(tasks.updates, isEmpty);
    await tap(tester, 'Send update');
    expect(tasks.updates, ['At the shop']);
    expect(find.text('Update sent'), findsWidgets);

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
        reporter: (name: 'Cara', phone: '+962770000000', deleted: true),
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
        reporter: (name: 'Deleted user', phone: null, deleted: true),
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
    await tester.scrollUntilVisible(find.text('Mall'), 200);
    await tap(tester, 'Mall');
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
    expect(find.text('Leaving'), findsOneWidget);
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
    expect(find.text('Leaving'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await stop(tester);
  });
}
