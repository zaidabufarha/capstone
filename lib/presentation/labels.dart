import 'package:material_ui/material_ui.dart';

import '../domain/task_request.dart';
import '../l10n/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;

  String formatDateTime(DateTime time) {
    final format = MaterialLocalizations.of(this);
    return '${format.formatMediumDate(time)} · '
        '${format.formatTimeOfDay(TimeOfDay.fromDateTime(time))}';
  }

  String formatPreferredTime(DateTime? time) =>
      time == null ? l10n.asSoonAsPossible : formatDateTime(time);
}

extension TaskLabels on AppLocalizations {
  String categoryName(TaskCategory category) => switch (category) {
    TaskCategory.exchange => categoryExchange,
    TaskCategory.repair => categoryRepair,
    TaskCategory.findItem => categoryFindItem,
    TaskCategory.custom => categoryCustom,
  };

  String categoryDescription(TaskCategory category) => switch (category) {
    TaskCategory.exchange => categoryExchangeDescription,
    TaskCategory.repair => categoryRepairDescription,
    TaskCategory.findItem => categoryFindItemDescription,
    TaskCategory.custom => categoryCustomDescription,
  };

  /// The customer's own title for custom tasks, the category name otherwise.
  String taskTitle(TaskRequest task) =>
      task.details[TaskField.title] ?? categoryName(task.category);

  String fieldLabel(TaskField field) => switch (field) {
    TaskField.title => fieldTitle,
    TaskField.place => fieldPlace,
    TaskField.item => fieldItem,
    TaskField.replacement => fieldReplacement,
    TaskField.problem => fieldProblem,
    TaskField.instructions => fieldInstructions,
    TaskField.outcome => fieldOutcome,
    TaskField.ifUnavailable => fieldIfUnavailable,
    TaskField.pickupAddress => fieldPickupAddress,
    TaskField.notes => fieldNotes,
  };

  String statusLabel(TaskStatus status) => switch (status) {
    TaskStatus.offered => statusOffered,
    TaskStatus.declined => statusDeclined,
    TaskStatus.accepted => statusAccepted,
    TaskStatus.inProgress => statusInProgress,
    TaskStatus.awaitingConfirmation => statusAwaitingConfirmation,
    TaskStatus.completed => statusCompleted,
  };
}

IconData categoryIcon(TaskCategory category) => switch (category) {
  TaskCategory.exchange => Icons.swap_horiz_rounded,
  TaskCategory.repair => Icons.build_rounded,
  TaskCategory.findItem => Icons.search_rounded,
  TaskCategory.custom => Icons.auto_awesome_rounded,
};

Color categoryColor(TaskCategory category) => switch (category) {
  TaskCategory.exchange => const Color(0xFF0F766E),
  TaskCategory.repair => const Color(0xFFB45309),
  TaskCategory.findItem => const Color(0xFF1D4ED8),
  TaskCategory.custom => const Color(0xFF7E22CE),
};

Color statusColor(TaskStatus status) => switch (status) {
  TaskStatus.offered => const Color(0xFFB45309),
  TaskStatus.declined => const Color(0xFFB91C1C),
  TaskStatus.accepted => const Color(0xFF1D4ED8),
  TaskStatus.inProgress => const Color(0xFF7E22CE),
  TaskStatus.awaitingConfirmation => const Color(0xFF0F766E),
  TaskStatus.completed => const Color(0xFF15803D),
};
