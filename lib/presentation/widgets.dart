import 'package:material_ui/material_ui.dart';

import '../domain/place.dart';
import '../domain/rating.dart';
import '../domain/task_request.dart';
import 'labels.dart';

class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.category, {super.key});

  final TaskCategory category;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(category);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(categoryIcon(category), color: color),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        context.l10n.statusLabel(status),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  const TaskCard(this.task, {super.key, required this.onTap});

  final TaskRequest task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryBadge(task.category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.taskTitle(task),
                      style: theme.titleMedium,
                    ),
                    Text(
                      context.l10n.placeOf(task.business, task.details),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    StatusChip(task.status),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    context.l10n.money(task.price),
                    style: theme.titleSmall,
                  ),
                  if (task.distanceKm case final km?)
                    Text(context.l10n.km(km), style: theme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card listing labelled values, used for review and task details.
class DetailsCard extends StatelessWidget {
  const DetailsCard({
    super.key,
    required this.category,
    required this.details,
    required this.preferredTime,
    this.business,
  });

  final TaskCategory category;
  final Map<TaskField, String> details;
  final DateTime? preferredTime;
  final Business? business;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = [
      if (business != null)
        (l10n.fieldPlace, l10n.placeOf(business, details)),
      for (final field in category.fields)
        if (details[field] case final value?) (l10n.fieldLabel(field), value),
      (l10n.preferredTime, context.formatPreferredTime(preferredTime)),
    ];
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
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
                  Text(value, style: theme.textTheme.bodyLarge),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class ResultNoteCard extends StatelessWidget {
  const ResultNoteCard(this.note, {super.key});

  final String note;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.receipt_long),
      title: Text(context.l10n.resultNote),
      subtitle: Text(note),
    ),
  );
}

/// A task's status changes, with their times.
class Timeline extends StatelessWidget {
  const Timeline(this.history, {super.key});

  final List<StatusEntry> history;

  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      children: [
        for (final entry in history)
          ListTile(
            dense: true,
            leading: Icon(
              Icons.check_circle,
              color: statusColor(entry.status),
            ),
            title: Text(context.l10n.statusLabel(entry.status)),
            subtitle: Text(context.formatDateTime(entry.at)),
          ),
      ],
    ),
  );
}

class PriceCard extends StatelessWidget {
  const PriceCard({super.key, required this.label, required this.price});

  final String label;
  final int price;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
            Text(
              context.l10n.money(price),
              style: theme.textTheme.headlineSmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Someone's score, with the role it is for.
class RatingLine extends StatelessWidget {
  const RatingLine(this.label, this.summary, {super.key});

  final String label;
  final RatingSummary summary;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.star_rounded, color: Color(0xFFF59E0B)),
    title: Text(label),
    trailing: Text(
      context.l10n.rating(summary),
      style: Theme.of(context).textTheme.titleMedium,
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class OfflineBar extends StatelessWidget {
  const OfflineBar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: colors.errorContainer,
        padding: const EdgeInsets.all(8),
        child: Text(
          context.l10n.offline,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.onErrorContainer),
        ),
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  const EmptyHint(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        spacing: 12,
        children: [
          Icon(icon, size: 40, color: color),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}
