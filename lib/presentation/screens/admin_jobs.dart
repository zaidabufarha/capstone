import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/admin_task.dart';
import '../../domain/task_request.dart';
import '../bloc/admin_cubit.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';
import 'admin_common.dart';

/// Every task: ongoing ones first, then finished and cancelled ones.
List<Widget> jobList(BuildContext context, List<AdminTask> tasks) {
  final l10n = context.l10n;
  final active = tasks.where((t) => t.isActive);
  final finished = tasks.where((t) => !t.isActive);
  return [
    if (active.isEmpty) EmptyHint(Icons.work_outline, l10n.noActiveJobs),
    for (final t in active) _JobTile(t),
    if (finished.isNotEmpty) SectionTitle(l10n.finishedJobs),
    for (final t in finished) _JobTile(t),
  ];
}

class _JobTile extends StatelessWidget {
  const _JobTile(this.task);

  final AdminTask task;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: CategoryBadge(task.category),
      title: Text(adminTaskTitle(context.l10n, task)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            '${task.customer.name} · ${context.l10n.placeOf(task.business, task.details)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          StatusChip(task.status),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _JobDetailScreen(task.id)),
      ),
    ),
  );
}

class _JobDetailScreen extends StatelessWidget {
  const _JobDetailScreen(this.taskId);

  final String taskId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<AdminCubit>().state;
    final task = state.tasks.where((t) => t.id == taskId).firstOrNull;

    // Open requests disappear when their customer deletes the account.
    if (task == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: EmptyHint(Icons.search_off, l10n.taskGone)),
      );
    }

    final cubit = context.read<AdminCubit>();
    VoidCallback? confirmThen(
      String question,
      String action,
      Future<String?> Function() command,
    ) => state.busy
        ? null
        : () async {
            if (!await confirmAction(context, question, action)) return;
            if (context.mounted) await runCommand(context, command());
          };

    return Scaffold(
      appBar: AppBar(title: Text(adminTaskTitle(l10n, task))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: AdminTaskSection(task),
      ),
      bottomNavigationBar: task.isActive
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    if (task.status == TaskStatus.awaitingConfirmation)
                      FilledButton(
                        onPressed: confirmThen(
                          l10n.confirmComplete,
                          l10n.markCompleted,
                          () => cubit.completeTask(task.id),
                        ),
                        child: Text(l10n.markCompleted),
                      ),
                    OutlinedButton(
                      onPressed: confirmThen(
                        l10n.confirmCancel,
                        l10n.cancelTask,
                        () => cubit.cancelTask(task.id),
                      ),
                      child: Text(l10n.cancelTask),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
