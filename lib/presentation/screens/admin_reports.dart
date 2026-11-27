import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/report.dart';
import '../bloc/admin_cubit.dart';
import '../labels.dart';
import '../widgets.dart';
import 'admin_common.dart';

/// Open complaints in full, then resolved ones as short rows.
List<Widget> reportList(BuildContext context, List<Report> reports) {
  final l10n = context.l10n;
  final open = reports.where((r) => r.isOpen);
  final resolved = reports.where((r) => !r.isOpen);
  return [
    if (open.isEmpty) EmptyHint(Icons.flag_outlined, l10n.noReports),
    for (final r in open) _ReportCard(r),
    if (resolved.isNotEmpty) SectionTitle(l10n.resolvedReports),
    for (final r in resolved) _ResolvedReportTile(r),
  ];
}

/// The complaint and the people involved.
List<(String, String)> _reportRows(BuildContext context, Report report) {
  final l10n = context.l10n;
  return [
    (
      l10n.reportReason,
      '${report.reason}\n${context.formatDateTime(report.createdAt)}',
    ),
    (l10n.reporter, personText(l10n, report.reporter)),
    (l10n.reportedPerson, personText(l10n, report.reported)),
    if (report.resolution case final resolution?)
      (
        l10n.resolvedBy,
        '${personText(l10n, resolution.by)}\n'
            '${context.formatDateTime(resolution.at)}',
      ),
  ];
}

Widget _resolveButton(BuildContext context, Report report) {
  final cubit = context.read<AdminCubit>();
  final busy = context.select<AdminCubit, bool>((c) => c.state.busy);
  return FilledButton(
    onPressed: busy
        ? null
        : () => runCommand(context, cubit.resolve(report.id)),
    child: Text(context.l10n.markResolved),
  );
}

void _openReport(BuildContext context, Report report) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => _ReportDetailScreen(report.id)));

class _ReportCard extends StatelessWidget {
  const _ReportCard(this.report);

  final Report report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdminCard(
      title: adminTaskTitle(l10n, report.task),
      rows: _reportRows(context, report),
      actions: [
        OutlinedButton(
          onPressed: () => _openReport(context, report),
          child: Text(l10n.viewDetails),
        ),
        _resolveButton(context, report),
      ],
    );
  }
}

class _ResolvedReportTile extends StatelessWidget {
  const _ResolvedReportTile(this.report);

  final Report report;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: CategoryBadge(report.task.category),
      title: Text(adminTaskTitle(context.l10n, report.task)),
      subtitle: Text(
        report.reason,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openReport(context, report),
    ),
  );
}

/// Everything about one report, including the task's timeline.
class _ReportDetailScreen extends StatelessWidget {
  const _ReportDetailScreen(this.reportId);

  final String reportId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Reports are never removed, so one that was opened stays in the list.
    final report = context.watch<AdminCubit>().state.reports.firstWhere(
      (r) => r.id == reportId,
    );

    return Scaffold(
      appBar: AppBar(title: Text(adminTaskTitle(l10n, report.task))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            AdminCard(
              title: l10n.reportSection,
              rows: _reportRows(context, report),
            ),
            SectionTitle(l10n.reportedTask),
            AdminTaskSection(report.task),
          ],
        ),
      ),
      bottomNavigationBar: report.isOpen
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: _resolveButton(context, report),
              ),
            )
          : null,
    );
  }
}
