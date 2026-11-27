import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/task_request.dart';
import '../bloc/task_bloc.dart';
import '../labels.dart';
import '../widgets.dart';

class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({
    super.key,
    required this.taskId,
    required this.asTasker,
  });

  final String taskId;
  final bool asTasker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final task = context.select<TaskBloc, TaskRequest>(
      (bloc) => bloc.state.firstWhere((t) => t.id == taskId),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.taskTitle(task))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              children: [
                CategoryBadge(task.category),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.categoryName(task.category))),
                StatusChip(task.status),
              ],
            ),
            PriceCard(
              label: asTasker ? l10n.youEarn : l10n.serviceFee,
              price: task.price,
            ),
            DetailsCard(
              category: task.category,
              details: task.details,
              preferredTime: task.preferredTime,
            ),
            if (task.resultNote case final note?)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long),
                  title: Text(l10n.resultNote),
                  subtitle: Text(note),
                ),
              ),
            SectionTitle(l10n.progress),
            _Timeline(task.history),
          ],
        ),
      ),
      // Pinned so the next action is always visible without scrolling.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: _Actions(task, asTasker: asTasker),
        ),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline(this.history);

  final List<StatusEntry> history;

  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      children: [
        for (final entry in history)
          ListTile(
            dense: true,
            leading: Icon(
              entry.update == null
                  ? Icons.check_circle
                  : Icons.chat_bubble_outline,
              color: statusColor(entry.status),
            ),
            title: Text(entry.update ?? context.l10n.statusLabel(entry.status)),
            subtitle: Text(context.formatDateTime(entry.at)),
          ),
      ],
    ),
  );
}

class _Actions extends StatelessWidget {
  const _Actions(this.task, {required this.asTasker});

  final TaskRequest task;
  final bool asTasker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void move(TaskStatus to, {String? note}) =>
        context.read<TaskBloc>().add(TaskMoved(task.id, to, note: note));
    Widget button(String label, TaskStatus to) =>
        FilledButton(onPressed: () => move(to), child: Text(label));
    Widget message(String text) => Text(text, textAlign: TextAlign.center);

    if (asTasker) {
      return switch (task.status) {
        TaskStatus.offered => Row(
          spacing: 12,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  move(TaskStatus.declined);
                  Navigator.of(context).pop();
                },
                child: Text(l10n.decline),
              ),
            ),
            Expanded(child: button(l10n.accept, TaskStatus.accepted)),
          ],
        ),
        TaskStatus.accepted => button(l10n.startTask, TaskStatus.inProgress),
        TaskStatus.inProgress => _ProgressForm(
          onUpdate: (text) =>
              context.read<TaskBloc>().add(TaskUpdateSent(task.id, text)),
          onDone: (note) => move(TaskStatus.awaitingConfirmation, note: note),
        ),
        TaskStatus.awaitingConfirmation => message(l10n.waitingForCustomer),
        TaskStatus.completed => message(l10n.taskCompleted),
        TaskStatus.declined => message(l10n.statusDeclined),
      };
    }

    return switch (task.status) {
      TaskStatus.offered => message(l10n.waitingForTasker),
      TaskStatus.declined => button(l10n.sendToAnother, TaskStatus.offered),
      TaskStatus.accepted => message(l10n.taskerAccepted),
      TaskStatus.inProgress => message(l10n.taskerWorking),
      TaskStatus.awaitingConfirmation => button(
        l10n.confirmCompletion,
        TaskStatus.completed,
      ),
      TaskStatus.completed => message(l10n.taskCompleted),
    };
  }
}

/// One text box, sent either as a progress update or as the final result.
class _ProgressForm extends StatefulWidget {
  const _ProgressForm({required this.onUpdate, required this.onDone});

  final ValueChanged<String> onUpdate;
  final ValueChanged<String> onDone;

  @override
  State<_ProgressForm> createState() => _ProgressFormState();
}

class _ProgressFormState extends State<_ProgressForm> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          TextFormField(
            controller: _note,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: l10n.updateOrResult,
              hintText: l10n.resultNoteHint,
            ),
            validator: (value) =>
                (value?.trim().isEmpty ?? true) ? l10n.requiredField : null,
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    widget.onUpdate(_note.text);
                    _note.clear();
                    FocusScope.of(context).unfocus();
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(l10n.updateSent)));
                  },
                  child: Text(l10n.sendUpdate),
                ),
              ),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      widget.onDone(_note.text);
                    }
                  },
                  child: Text(l10n.markDone),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
