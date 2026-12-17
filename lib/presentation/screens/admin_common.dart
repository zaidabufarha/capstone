import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/admin_repository.dart';
import '../../domain/admin_task.dart';
import '../../domain/task_request.dart';
import '../../l10n/app_localizations.dart';
import '../labels.dart';
import '../map_widgets.dart';
import '../widgets.dart';
import 'chat_screen.dart';

/// A card of labelled values with action buttons underneath.
class AdminCard extends StatelessWidget {
  const AdminCard({
    super.key,
    required this.title,
    required this.rows,
    this.extra = const [],
    this.actions = const [],
  });

  final String title;
  final List<(String, String)> rows;

  /// Shown between the rows and the actions.
  final List<Widget> extra;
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
            ...extra,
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

/// Name, number and score, marked when the account has since been deleted.
String personText(AppLocalizations l10n, Person person) => [
  if (person.phone case final phone?) ...[person.name, phone],
  if (person.rating case final rating?) l10n.rating(rating),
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
            if (task.starsForTasker case final stars?)
              (l10n.starsForTasker, l10n.stars(stars)),
            if (task.starsForCustomer case final stars?)
              (l10n.starsForCustomer, l10n.stars(stars)),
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
        if (task.tasker != null)
          OutlinedButton.icon(
            onPressed: () {
              final admin = context.read<AdminRepository>();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChatScreen(
                    title: l10n.chat,
                    load: () => admin.messages(task.id),
                    image: admin.image,
                    senders: (
                      mine: l10n.customerLabel,
                      other: l10n.taskerLabel,
                    ),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(l10n.chat),
          ),
        DetailsCard(
          category: task.category,
          details: task.details,
          preferredTime: task.preferredTime,
          business: task.business,
        ),
        TaskMap(business: task.business, pickup: task.pickup),
        if (task.tripKm case final km?)
          Text(l10n.roundTrip(l10n.km(km)), textAlign: TextAlign.center),
        if (task.resultNote case final note?) ResultNoteCard(note),
        SectionTitle(l10n.progress),
        Timeline(task.history),
      ],
    );
  }
}
