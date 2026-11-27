import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/task_request.dart';
import '../../domain/user.dart';
import '../bloc/auth_cubit.dart';
import '../bloc/task_bloc.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';
import 'application_screen.dart';
import 'request_form_screen.dart';
import 'settings_view.dart';
import 'task_detail_screen.dart';

/// One account, two sides: the tabs switch between customer and tasker.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _tab = 0;

  void _poll() {
    context.read<TaskBloc>().add(const TasksRefreshed());
    final auth = context.read<AuthCubit>();
    // Approval happens on an admin's phone, so keep asking while we wait.
    if (auth.state case SignedIn(:final user)
        when user.taskerStatus == TaskerStatus.pending) {
      auth.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthCubit>().state;
    if (auth is! SignedIn) return const SizedBox.shrink();
    final state = context.watch<TaskBloc>().state;
    final offers = state.board.offers.length;

    return BlocListener<TaskBloc, TaskState>(
      listenWhen: (before, after) => before.busy && !after.busy,
      listener: (context, state) {
        if (state.error case final error?) context.showError(error);
      },
      child: Poller(
        onTick: _poll,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              _tab == 2 ? l10n.tabSettings : l10n.appName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: Column(
            children: [
              if (state.offline) const OfflineBar(),
              Expanded(
                child: switch (_tab) {
                  0 => _CustomerView(state),
                  1 => _TaskerView(state, auth.user),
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
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                label: l10n.tabSettings,
              ),
            ],
          ),
        ),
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

/// A list that can be pulled down to refresh.
class _Refreshable extends StatelessWidget {
  const _Refreshable({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () async {
      final bloc = context.read<TaskBloc>()..add(const TasksRefreshed());
      await bloc.stream.first.timeout(
        const Duration(seconds: 10),
        onTimeout: () => bloc.state,
      );
    },
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: children,
    ),
  );
}

/// Cards for [tasks], or [empty] when there are none yet.
List<Widget> _taskList(
  BuildContext context,
  TaskState state,
  List<TaskRequest> tasks,
  Widget empty, {
  bool asTasker = false,
}) => [
  if (tasks.isEmpty)
    state.loaded || state.offline
        ? empty
        : const Center(child: CircularProgressIndicator()),
  for (final task in tasks) ...[
    TaskCard(task, onTap: () => _openTask(context, task, asTasker: asTasker)),
    const SizedBox(height: 10),
  ],
];

class _CustomerView extends StatelessWidget {
  const _CustomerView(this.state);

  final TaskState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Refreshable(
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
        ..._taskList(
          context,
          state,
          state.board.requests,
          EmptyHint(Icons.inbox_outlined, l10n.noRequests),
        ),
      ],
    );
  }
}

class _TaskerView extends StatelessWidget {
  const _TaskerView(this.state, this.user);

  final TaskState state;
  final User user;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (user.taskerStatus != TaskerStatus.approved) {
      final pending = user.taskerStatus == TaskerStatus.pending;
      return _Refreshable(
        children: [
          EmptyHint(
            pending ? Icons.hourglass_top : Icons.handshake_outlined,
            switch (user.taskerStatus) {
              TaskerStatus.pending => l10n.applicationPending,
              TaskerStatus.rejected => l10n.applicationRejected,
              _ => l10n.becomeTaskerText,
            },
          ),
          if (!pending)
            FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ApplicationScreen(phone: user.phone),
                ),
              ),
              child: Text(
                user.taskerStatus == TaskerStatus.rejected
                    ? l10n.applyAgain
                    : l10n.becomeTasker,
              ),
            ),
        ],
      );
    }

    return _Refreshable(
      children: [
        SectionTitle(l10n.newOffers),
        const SizedBox(height: 12),
        ..._taskList(
          context,
          state,
          state.board.offers,
          EmptyHint(Icons.notifications_none, l10n.noOffers),
          asTasker: true,
        ),
        const SizedBox(height: 8),
        SectionTitle(l10n.myJobs),
        const SizedBox(height: 12),
        ..._taskList(
          context,
          state,
          state.board.jobs,
          EmptyHint(Icons.work_outline, l10n.noJobs),
          asTasker: true,
        ),
      ],
    );
  }
}
