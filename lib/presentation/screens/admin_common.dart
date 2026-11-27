import 'package:material_ui/material_ui.dart';

import '../../domain/admin_task.dart';
import '../../domain/task_request.dart';
import '../../l10n/app_localizations.dart';
import '../labels.dart';
import '../widgets.dart';

/// A card of labelled values with action buttons underneath.
class AdminCard extends StatelessWidget {
  const AdminCard({
    super.key,
    required this.title,
    required this.rows,
    this.actions = const [],
  });

  final String title;
  final List<(String, String)> rows;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(title, style: theme.textTheme.titleLarge),
            for (final (label, value) in rows)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  // Selectable so numbers can be copied into the dialler.
                  SelectableText(value),
                ],
              ),
            if (actions.isNotEmpty)
              Row(
                spacing: 12,
                children: [for (final a in actions) Expanded(child: a)],
              ),
          ],
        ),
      ),
    );
  }
}

/// Runs an admin command and shows why it failed, if it did.
Future<void> runCommand(BuildContext context, Future<String?> command) async {
  final error = await command;
  if (error != null && context.mounted) context.showError(error);
}

String adminTaskTitle(AppLocalizations l10n, AdminTask task) =>
    task.details[TaskField.title] ?? l10n.categoryName(task.category);

/// Name and number, marked when the account has since been deleted.
String personText(AppLocalizations l10n, Person person) => [
  if (person.phone case final phone?) ...[person.name, phone],
  if (person.deleted) l10n.deletedUser,
].join('\n');

/// Everything about a task: who is involved, what was asked and what happened.
class AdminTaskSection extends StatelessWidget {
  const AdminTaskSection(this.task, {super.key});

  final AdminTask task;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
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
        AdminCard(
          title: l10n.people,
          rows: [
            (l10n.customerLabel, personText(l10n, task.customer)),
            (
              l10n.taskerLabel,
              task.tasker == null
                  ? l10n.noTasker
                  : personText(l10n, task.tasker!),
            ),
            if (task.closedBy case final person?)
              (
                task.status == TaskStatus.cancelled
                    ? l10n.cancelledBy
                    : l10n.completedBy,
                personText(l10n, person),
              ),
          ],
        ),
        PriceCard(label: l10n.serviceFee, price: task.price),
        DetailsCard(
          category: task.category,
          details: task.details,
          preferredTime: task.preferredTime,
        ),
        if (task.resultNote case final note?) ResultNoteCard(note),
        SectionTitle(l10n.progress),
        Timeline(task.history),
      ],
    );
  }
}
