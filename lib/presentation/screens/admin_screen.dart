import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/report.dart';
import '../../domain/task_request.dart';
import '../../domain/tasker_application.dart';
import '../bloc/admin_cubit.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';
import 'settings_view.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<AdminCubit>();
    final state = context.watch<AdminCubit>().state;
    Widget badge(IconData icon, int count) =>
        Badge.count(count: count, isLabelVisible: count > 0, child: Icon(icon));

    Widget list(List<Widget> cards, IconData icon, String empty) {
      if (!state.loaded) {
        return const Center(child: CircularProgressIndicator());
      }
      return RefreshIndicator(
        onRefresh: cubit.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (cards.isEmpty) EmptyHint(icon, empty),
            for (final card in cards) ...[card, const SizedBox(height: 10)],
          ],
        ),
      );
    }

    return Poller(
      onTick: cubit.refresh,
      child: Scaffold(
        appBar: AppBar(
          title: Text(switch (_tab) {
            0 => l10n.tabApplicants,
            1 => l10n.tabReports,
            _ => l10n.tabSettings,
          }),
        ),
        body: Column(
          children: [
            if (state.offline) const OfflineBar(),
            Expanded(
              child: switch (_tab) {
                0 => list(
                  [for (final a in state.applicants) _ApplicantCard(a)],
                  Icons.how_to_reg_outlined,
                  l10n.noApplicants,
                ),
                1 => list(
                  [for (final r in state.reports) _ReportCard(r)],
                  Icons.flag_outlined,
                  l10n.noReports,
                ),
                _ => const SettingsView(),
              },
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (tab) => setState(() => _tab = tab),
          destinations: [
            NavigationDestination(
              icon: badge(Icons.how_to_reg_outlined, state.applicants.length),
              label: l10n.tabApplicants,
            ),
            NavigationDestination(
              icon: badge(Icons.flag_outlined, state.reports.length),
              label: l10n.tabReports,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              label: l10n.tabSettings,
            ),
          ],
        ),
      ),
    );
  }
}

/// A card of labelled values with action buttons underneath.
class _AdminCard extends StatelessWidget {
  const _AdminCard({
    required this.title,
    required this.rows,
    required this.actions,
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

Future<void> _run(BuildContext context, Future<String?> command) async {
  final error = await command;
  if (error != null && context.mounted) context.showError(error);
}

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard(this.applicant);

  final Applicant applicant;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<AdminCubit>();
    final busy = context.select<AdminCubit, bool>((c) => c.state.busy);
    final a = applicant.application;
    VoidCallback? decide(bool approve) => busy
        ? null
        : () => _run(context, cubit.decide(applicant.userId, approve: approve));

    return _AdminCard(
      title: applicant.name,
      rows: [
        (l10n.contactPhone, a.contactPhone),
        (l10n.phoneNumber, applicant.phone),
        (
          l10n.availableDays,
          [
            for (final day in Weekday.values)
              if (a.days.contains(day)) l10n.weekdayName(day),
          ].join(' · '),
        ),
        ('${l10n.fromTime} – ${l10n.toTime}', '${a.fromTime} – ${a.toTime}'),
        (l10n.taskTypes, a.categories.map(l10n.categoryName).join('\n')),
        (l10n.areas, a.areas),
        if (a.notes.isNotEmpty) (l10n.fieldNotes, a.notes),
      ],
      actions: [
        OutlinedButton(onPressed: decide(false), child: Text(l10n.reject)),
        FilledButton(onPressed: decide(true), child: Text(l10n.approve)),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard(this.report);

  final Report report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<AdminCubit>();
    final busy = context.select<AdminCubit, bool>((c) => c.state.busy);
    String person(Person p) => p.phone.startsWith('deleted:')
        ? l10n.deletedUser
        : '${p.name}\n${p.phone}';

    return _AdminCard(
      title:
          report.details[TaskField.title] ?? l10n.categoryName(report.category),
      rows: [
        (
          l10n.reportReason,
          '${report.reason}\n${context.formatDateTime(report.createdAt)}',
        ),
        (l10n.reporter, person(report.reporter)),
        (l10n.reportedPerson, person(report.reported)),
        (l10n.fieldPlace, report.details[TaskField.place] ?? ''),
        (l10n.progress, l10n.statusLabel(report.taskStatus)),
      ],
      actions: [
        FilledButton(
          onPressed: busy
              ? null
              : () => _run(context, cubit.resolve(report.id)),
          child: Text(l10n.resolve),
        ),
      ],
    );
  }
}
