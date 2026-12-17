import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/admin_repository.dart';
import '../../domain/tasker_application.dart';
import '../bloc/admin_cubit.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';
import '../map_widgets.dart';
import 'admin_common.dart';
import 'admin_jobs.dart';
import 'admin_reports.dart';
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

    Widget list(List<Widget> children) {
      if (!state.loaded) {
        return const Center(child: CircularProgressIndicator());
      }
      return RefreshIndicator(
        onRefresh: cubit.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            for (final child in children) ...[
              child,
              const SizedBox(height: 10),
            ],
          ],
        ),
      );
    }

    final openReports = state.reports.where((r) => r.isOpen).length;

    return Poller(
      onTick: cubit.refresh,
      child: Scaffold(
        appBar: AppBar(
          title: Text(switch (_tab) {
            0 => l10n.tabApplicants,
            1 => l10n.tabReports,
            2 => l10n.tabJobs,
            _ => l10n.tabSettings,
          }),
        ),
        body: Column(
          children: [
            if (state.offline) const OfflineBar(),
            Expanded(
              child: switch (_tab) {
                0 => list([
                  if (state.applicants.isEmpty)
                    EmptyHint(Icons.how_to_reg_outlined, l10n.noApplicants),
                  for (final a in state.applicants) _ApplicantCard(a),
                ]),
                1 => list(reportList(context, state.reports)),
                2 => list(jobList(context, state.tasks)),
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
              icon: badge(Icons.flag_outlined, openReports),
              label: l10n.tabReports,
            ),
            NavigationDestination(
              icon: const Icon(Icons.work_outline),
              label: l10n.tabJobs,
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
        : () => runCommand(
            context,
            cubit.decide(applicant.userId, approve: approve),
          );

    return AdminCard(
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
        (
          l10n.workArea,
          [
            l10n.radius(a.radiusKm),
            if (a.home != null) l10n.homeArea,
            if (a.followMe)
              a.followInBackground ? l10n.followInBackground : l10n.followMe,
          ].join(' · '),
        ),
        (l10n.asCustomer, l10n.rating(applicant.rating)),
        if (a.notes.isNotEmpty) (l10n.notesForAdmins, a.notes),
      ],
      extra: [
        Row(
          spacing: 8,
          children: [
            for (final id in [
              applicant.photoIds.front,
              applicant.photoIds.back,
              applicant.photoIds.selfie,
            ])
              Expanded(
                child: StoredPhoto(
                  key: ValueKey(id),
                  load: () => context.read<AdminRepository>().image(id),
                  size: 100,
                ),
              ),
          ],
        ),
        if (a.home case final home?)
          TextButton.icon(
            onPressed: () => openDirections(home),
            icon: const Icon(Icons.map_outlined),
            label: Text(l10n.homeArea),
          ),
      ],
      actions: [
        OutlinedButton(onPressed: decide(false), child: Text(l10n.reject)),
        FilledButton(onPressed: decide(true), child: Text(l10n.approve)),
      ],
    );
  }
}
