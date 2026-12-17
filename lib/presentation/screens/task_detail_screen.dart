import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/task_repository.dart';
import '../../domain/task_request.dart';
import '../../l10n/app_localizations.dart';
import '../bloc/task_bloc.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../map_widgets.dart';
import '../widgets.dart';
import 'chat_screen.dart';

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
    final board = context.watch<TaskBloc>().state.board;
    final task = (asTasker ? [...board.jobs, ...board.offers] : board.requests)
        .where((t) => t.id == taskId)
        .firstOrNull;

    // For example, another tasker accepted it while we were reading.
    if (task == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: EmptyHint(Icons.search_off, l10n.taskGone)),
      );
    }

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
            if (task.status == TaskStatus.completed) _RatingCard(task),
            if (task.otherRating case final rating?)
              Card(
                child: RatingLine(
                  asTasker ? l10n.customerLabel : l10n.taskerLabel,
                  rating,
                ),
              ),
            if (task.hasTasker)
              OutlinedButton.icon(
                onPressed: () {
                  final tasks = context.read<TaskRepository>();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChatScreen(
                        taskId: task.id,
                        title: l10n.chat,
                        load: () => tasks.messages(task.id),
                        image: tasks.image,
                        send: task.chatOpen
                            ? ({text, photo}) => tasks.sendMessage(
                                task.id,
                                text: text,
                                photo: photo,
                              )
                            : null,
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
            TaskMap(
              business: task.business,
              pickup: task.pickup,
              tasker: task.taskerLocation?.point,
              directions: asTasker,
            ),
            if (task.taskerLocation case (:final at, point: _) when !asTasker)
              Text(
                l10n.taskerSeenAt(context.formatDateTime(at)),
                textAlign: TextAlign.center,
              ),
            if (task.tripKm case final km?)
              Text(l10n.roundTrip(l10n.km(km)), textAlign: TextAlign.center),
            if (task.resultNote case final note?) ResultNoteCard(note),
            SectionTitle(l10n.progress),
            Timeline(task.history),
            if (task.reported)
              Text(l10n.alreadyReportedNote, textAlign: TextAlign.center)
            else if (task.hasTasker)
              TextButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _ReportDialog(task.id),
                ),
                icon: const Icon(Icons.flag_outlined),
                label: Text(l10n.reportProblem),
              ),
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

class _Actions extends StatelessWidget {
  const _Actions(this.task, {required this.asTasker});

  final TaskRequest task;
  final bool asTasker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = context.select<TaskBloc, bool>((bloc) => bloc.state.busy);
    VoidCallback? act(TaskAction action) => busy
        ? null
        : () => context.read<TaskBloc>().add(TaskActed(task.id, action));
    Widget button(String label, TaskAction action) =>
        FilledButton(onPressed: act(action), child: Text(label));
    Widget message(String text) => Text(text, textAlign: TextAlign.center);

    if (asTasker) {
      return switch (task.status) {
        TaskStatus.offered => Row(
          spacing: 12,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: busy
                    ? null
                    : () {
                        act(TaskAction.decline)!();
                        Navigator.of(context).pop();
                      },
                child: Text(l10n.decline),
              ),
            ),
            Expanded(child: button(l10n.accept, TaskAction.accept)),
          ],
        ),
        TaskStatus.accepted => button(l10n.startTask, TaskAction.start),
        TaskStatus.inProgress => _FinishForm(task.id),
        TaskStatus.awaitingConfirmation => message(l10n.waitingForCustomer),
        TaskStatus.completed ||
        TaskStatus.cancelled => message(_endedText(l10n)),
      };
    }

    // The customer may withdraw until the work starts.
    Widget cancellable(String text) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        message(text),
        OutlinedButton(
          onPressed: busy
              ? null
              : () async {
                  final bloc = context.read<TaskBloc>();
                  if (await confirmAction(
                    context,
                    l10n.confirmCancel,
                    l10n.cancelTask,
                  )) {
                    bloc.add(TaskActed(task.id, TaskAction.cancel));
                  }
                },
          child: Text(l10n.cancelRequest),
        ),
      ],
    );

    return switch (task.status) {
      TaskStatus.offered => cancellable(l10n.waitingForTasker),
      TaskStatus.accepted => cancellable(l10n.taskerAccepted),
      TaskStatus.inProgress => message(l10n.taskerWorking),
      TaskStatus.awaitingConfirmation => button(
        l10n.confirmCompletion,
        TaskAction.confirm,
      ),
      TaskStatus.completed || TaskStatus.cancelled => message(_endedText(l10n)),
    };
  }

  String _endedText(AppLocalizations l10n) {
    if (task.status == TaskStatus.completed) {
      return task.closedBy == Closer.admin
          ? l10n.completedByAdmin
          : l10n.taskCompleted;
    }
    if (task.closedBy == Closer.admin) return l10n.cancelledByAdmin;
    return asTasker ? l10n.cancelledByCustomer : l10n.cancelledByYou;
  }
}

/// The result note, sent when the tasker marks the work done.
class _FinishForm extends StatefulWidget {
  const _FinishForm(this.taskId);

  final String taskId;

  @override
  State<_FinishForm> createState() => _FinishFormState();
}

class _FinishFormState extends State<_FinishForm> {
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
    final busy = context.select<TaskBloc, bool>((bloc) => bloc.state.busy);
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
            inputFormatters: [LengthLimitingTextInputFormatter(1000)],
            decoration: InputDecoration(
              labelText: l10n.resultNote,
              hintText: l10n.resultNoteHint,
            ),
            validator: (value) =>
                (value?.trim().isEmpty ?? true) ? l10n.requiredField : null,
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () {
                    if (!_formKey.currentState!.validate()) return;
                    FocusScope.of(context).unfocus();
                    context.read<TaskBloc>().add(
                      TaskActed(
                        widget.taskId,
                        TaskAction.finish,
                        text: _note.text.trim(),
                      ),
                    );
                  },
            child: Text(l10n.markDone),
          ),
        ],
      ),
    );
  }
}

/// Asks for stars once a task is completed; skipping hides it for now.
class _RatingCard extends StatefulWidget {
  const _RatingCard(this.task);

  final TaskRequest task;

  @override
  State<_RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends State<_RatingCard> {
  var _skipped = false;

  /// Picked but not sent yet.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final given = widget.task.myRating;
    if (_skipped && given == null) return const SizedBox.shrink();
    final busy = context.select<TaskBloc, bool>((bloc) => bloc.state.busy);
    final shown = given ?? _picked ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 4,
          children: [
            Text(given == null ? l10n.rateTitle : l10n.youRated),
            // Five on the right in Arabic too, as people expect.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var stars = 1; stars <= 5; stars++)
                    IconButton(
                      tooltip: l10n.stars(stars),
                      onPressed: given != null
                          ? null
                          : () => setState(() => _picked = stars),
                      icon: Icon(
                        stars <= shown
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 36,
                        color: const Color(0xFFF59E0B),
                      ),
                    ),
                ],
              ),
            ),
            if (given == null)
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => setState(() => _skipped = true),
                      child: Text(l10n.skip),
                    ),
                  ),
                  Expanded(
                    child: FilledButton(
                      onPressed: _picked == null || busy
                          ? null
                          : () => context.read<TaskBloc>().add(
                              TaskRated(widget.task.id, _picked!),
                            ),
                      child: Text(l10n.submitRating),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog(this.taskId);

  final String taskId;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _reason = TextEditingController();
  var _sending = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = context.select<TaskBloc, bool>((bloc) => bloc.state.busy);
    return BlocListener<TaskBloc, TaskState>(
      listenWhen: (before, after) => _sending && before.busy && !after.busy,
      listener: (context, state) {
        _sending = false;
        if (state.error != null) return;
        context.showMessage(l10n.reportSent);
        Navigator.of(context).pop();
      },
      child: AlertDialog(
        title: Text(l10n.reportProblem),
        // Full width from the start, so it does not grow while typing.
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: _reason,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            maxLength: 1000,
            decoration: InputDecoration(labelText: l10n.reportReason),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () {
                    final text = _reason.text.trim();
                    if (text.isEmpty) {
                      context.showMessage(l10n.requiredField);
                      return;
                    }
                    _sending = true;
                    context.read<TaskBloc>().add(
                      TaskActed(widget.taskId, TaskAction.report, text: text),
                    );
                  },
            child: Text(l10n.send),
          ),
        ],
      ),
    );
  }
}
