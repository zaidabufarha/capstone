import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/task_request.dart';
import '../bloc/locale_cubit.dart';
import '../bloc/task_bloc.dart';
import '../labels.dart';
import '../widgets.dart';
import 'request_form_screen.dart';
import 'task_detail_screen.dart';

/// One account, two sides: the tabs switch between customer and tasker.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tasks = context.watch<TaskBloc>().state;
    final offers = tasks.where((t) => t.status == TaskStatus.offered).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.appName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton.icon(
            onPressed: context.read<LocaleCubit>().toggle,
            icon: const Icon(Icons.language),
            label: Text(l10n.switchLanguage),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _tab == 0 ? _CustomerView(tasks) : _TaskerView(tasks),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (tab) => setState(() => _tab = tab),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.add_task),
            label: l10n.tabRequest,
          ),
          NavigationDestination(
            icon: Badge.count(
              count: offers,
              isLabelVisible: offers > 0,
              child: const Icon(Icons.work_outline),
            ),
            label: l10n.tabWork,
          ),
        ],
      ),
    );
  }
}

void _openTask(
  BuildContext context,
  TaskRequest task, {
  bool asTasker = false,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TaskDetailScreen(taskId: task.id, asTasker: asTasker),
    ),
  );
}

class _CustomerView extends StatelessWidget {
  const _CustomerView(this.tasks);

  final List<TaskRequest> tasks;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle(l10n.homeHeading),
        const SizedBox(height: 12),
        for (final category in TaskCategory.values) ...[
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 4,
              ),
              leading: CategoryBadge(category),
              title: Text(l10n.categoryName(category)),
              subtitle: Text(l10n.categoryDescription(category)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RequestFormScreen(category: category),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        SectionTitle(l10n.myRequests),
        const SizedBox(height: 12),
        if (tasks.isEmpty) EmptyHint(Icons.inbox_outlined, l10n.noRequests),
        for (final task in tasks) ...[
          TaskCard(task, onTap: () => _openTask(context, task)),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _TaskerView extends StatelessWidget {
  const _TaskerView(this.tasks);

  final List<TaskRequest> tasks;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final offers = tasks.where((t) => t.status == TaskStatus.offered);
    final jobs = tasks.where(
      (t) => t.status != TaskStatus.offered && t.status != TaskStatus.declined,
    );

    Iterable<Widget> cards(Iterable<TaskRequest> list) => list.expand(
      (task) => [
        TaskCard(task, onTap: () => _openTask(context, task, asTasker: true)),
        const SizedBox(height: 10),
      ],
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle(l10n.newOffers),
        const SizedBox(height: 12),
        if (offers.isEmpty) EmptyHint(Icons.notifications_none, l10n.noOffers),
        ...cards(offers),
        const SizedBox(height: 8),
        SectionTitle(l10n.myJobs),
        const SizedBox(height: 12),
        if (jobs.isEmpty) EmptyHint(Icons.work_outline, l10n.noJobs),
        ...cards(jobs),
      ],
    );
  }
}
