import 'package:material_ui/material_ui.dart';

import '../domain/place.dart';
import '../domain/rating.dart';
import '../domain/task_request.dart';
import '../domain/tasker_application.dart';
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

  /// Replaces any message still showing, so news is never queued behind old news.
  void showMessage(String text) => ScaffoldMessenger.of(this)
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  void showError(String code) => showMessage(l10n.errorText(code));
}

extension TaskLabels on AppLocalizations {
  /// Prices come in fils; distance pricing makes quarters of a dinar.
  String money(int fils) => price(
    fils % 1000 == 0
        ? '${fils ~/ 1000}'
        : (fils / 1000).toStringAsFixed(fils % 100 == 0 ? 1 : 2),
  );

  String km(double value) => kilometres(value.toStringAsFixed(1));

  /// "New" until there are enough ratings to mean something.
  String rating(RatingSummary summary) => switch (summary.score) {
    final score? => ratingScore(score.toStringAsFixed(1), summary.count),
    null => ratingNew,
  };

  /// The partner shop, or the place a custom task names.
  String placeOf(Business? business, Map<TaskField, String> details) =>
      business?.label(arabic: localeName == 'ar') ??
      details[TaskField.place] ??
      '';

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
    TaskStatus.accepted => statusAccepted,
    TaskStatus.inProgress => statusInProgress,
    TaskStatus.awaitingConfirmation => statusAwaitingConfirmation,
    TaskStatus.completed => statusCompleted,
    TaskStatus.cancelled => statusCancelled,
  };

  String weekdayName(Weekday day) => switch (day) {
    Weekday.sat => daySat,
    Weekday.sun => daySun,
    Weekday.mon => dayMon,
    Weekday.tue => dayTue,
    Weekday.wed => dayWed,
    Weekday.thu => dayThu,
    Weekday.fri => dayFri,
  };

  /// Codes come from the server; see backend/src.
  String errorText(String code) => switch (code) {
    'INVALID_PHONE' => invalidPhone,
    'WEAK_PASSWORD' => shortPassword,
    'WRONG_OTP' => errorWrongOtp,
    'PHONE_TAKEN' => errorPhoneTaken,
    'WRONG_LOGIN' => errorWrongLogin,
    'UNAUTHORIZED' => errorSignedOut,
    'WRONG_PASSWORD' => errorWrongPassword,
    'ACTIVE_TASKS' => errorActiveTasks,
    'FORBIDDEN' || 'NOT_APPROVED' || 'ADMIN_CANNOT_DELETE' => errorNotAllowed,
    'TASK_TAKEN' => errorTaskTaken,
    'TASK_CHANGED' ||
    'TRY_AGAIN' ||
    'ALREADY_DECIDED' ||
    'ALREADY_APPROVED' => errorChanged,
    'ALREADY_REPORTED' => errorAlreadyReported,
    'CHAT_CLOSED' || 'ALREADY_RATED' || 'UNKNOWN_BUSINESS' => errorChanged,
    'INVALID_IMAGE' => errorInvalidImage,
    'MAPS_NOT_CONFIGURED' || 'MAPS_UNAVAILABLE' || 'NO_ROUTE' => errorMaps,
    'NO_AREA' => errorNoArea,
    'TIME_IN_PAST' => timeInPast,
    'NETWORK' => errorNetwork,
    _ => errorGeneric,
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
  TaskStatus.accepted => const Color(0xFF1D4ED8),
  TaskStatus.inProgress => const Color(0xFF7E22CE),
  TaskStatus.awaitingConfirmation => const Color(0xFF0F766E),
  TaskStatus.completed => const Color(0xFF15803D),
  TaskStatus.cancelled => const Color(0xFF6B7280),
};
