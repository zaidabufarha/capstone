import 'package:capstone/data/in_memory_task_repository.dart';
import 'package:capstone/domain/task_request.dart';
import 'package:capstone/presentation/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('task rules reject bad input and illegal moves', () {
    final now = DateTime(2026);
    expect(
      () => TaskRequest.create(
        id: '1',
        category: TaskCategory.findItem,
        details: {TaskField.item: '  '},
        now: now,
      ),
      throwsArgumentError,
    );

    final task = TaskRequest.create(
      id: '1',
      category: TaskCategory.findItem,
      details: {
        TaskField.place: 'Mall',
        TaskField.item: 'Charger',
        TaskField.ifUnavailable: 'Call me',
      },
      now: now,
    );
    expect(task.price, TaskCategory.findItem.basePrice);
    expect(() => task.moveTo(TaskStatus.completed, now), throwsStateError);

    final working = task
        .moveTo(TaskStatus.accepted, now)
        .moveTo(TaskStatus.inProgress, now);
    expect(
      working.canMoveTo(TaskStatus.awaitingConfirmation, note: ' '),
      isFalse,
    );
    expect(working.canAddUpdate(' '), isFalse);
    expect(() => task.addUpdate('Early', now), throwsStateError);
    expect(working.addUpdate('On my way', now).status, TaskStatus.inProgress);
  });

  testWidgets('request, decline, resend, accept, finish, confirm', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(App(repository: InMemoryTaskRepository()));

    Future<void> tap(String text) async {
      final finder = find.text(text).last;
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap('Find an item');
    await tap('Review request');
    expect(find.text('This field is required'), findsNWidgets(3));

    for (final field in [
      TaskField.place,
      TaskField.item,
      TaskField.ifUnavailable,
    ]) {
      await tester.enterText(find.byKey(ValueKey(field)), field.name);
    }
    await tap('Review request');
    expect(find.text('JOD 4'), findsOneWidget);
    await tap('Pay and send request');

    await tap('Work');
    await tap('Find an item');
    await tap('Decline');

    await tap('Get help');
    // The first match is the category, the last is the request card.
    await tester.scrollUntilVisible(find.text('Declined'), 200);
    await tap('Declined');
    await tap('Send to another tasker');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap('Work');
    await tap('Find an item');
    await tap('Accept');
    await tap('Start task');
    await tap('Mark as done');
    expect(find.text('This field is required'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Waiting at the shop');
    await tap('Send update');
    // Only the timeline shows it now: the box was cleared.
    expect(find.text('Waiting at the shop'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Receipt 17');
    await tap('Mark as done');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap('Get help');
    await tester.scrollUntilVisible(find.text('Awaiting confirmation'), 200);
    await tap('Awaiting confirmation');
    expect(find.text('Receipt 17'), findsOneWidget);
    expect(find.text('Waiting at the shop'), findsOneWidget);
    await tap('Confirm completion');
    expect(find.text('This task is complete.'), findsOneWidget);

    // Arabic switches the whole app to right-to-left.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('العربية');
    expect(find.text('مشاوير'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('مشاوير'))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });
}
