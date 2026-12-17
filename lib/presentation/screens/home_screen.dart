import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/auth_repository.dart';
import '../../domain/device.dart';
import '../../domain/failure.dart';
import '../../domain/task_request.dart';
import '../../domain/user.dart';
import '../bloc/auth_cubit.dart';
import '../bloc/locale_cubit.dart';
import '../bloc/task_bloc.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';
import 'application_screen.dart';
import 'chat_screen.dart';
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

  /// Offers already on screen once; null until the first board arrives, so
  /// offers waiting at sign-in don't take over the screen.
  Set<String>? _seenOffers;
  final _subscriptions = <StreamSubscription<Object?>>[];
  String? _pushAddress;

  @override
  void initState() {
    super.initState();
    final push = context.read<PushNotifications?>();
    if (push == null) return;
    push.start((address) {
      if (!mounted) return;
      _pushAddress = address;
      _registerDevice();
    });
    _subscriptions
      ..add(push.received.listen(_onPush))
      ..add(push.opened.listen(_openFromNotification));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  Future<void> _registerDevice() async {
    final address = _pushAddress;
    if (address == null) return;
    try {
      await context.read<AuthRepository>().registerDevice(
        address,
        context.read<LocaleCubit>().state.languageCode,
      );
    } on Failure {
      // Tried again on the next language change or app start.
    }
  }

  /// The phone stays quiet while the app is open, so show it here.
  void _onPush(PushMessage push) {
    _poll();
    // New offers take over the screen once the refresh brings them in.
    if (push.kind == 'offer') return;
    if (push.kind == 'message' && push.taskId == ChatScreen.showing) return;
    final taskId = push.taskId;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${push.title}\n${push.body}'),
          duration: const Duration(seconds: 6),
          // A snack bar with a button stays forever unless told otherwise.
          persist: false,
          action: taskId == null
              ? null
              : SnackBarAction(
                  label: context.l10n.open,
                  onPressed: () => _openFromNotification(taskId),
                ),
        ),
      );
  }

  Future<void> _openFromNotification(String taskId) async {
    final bloc = context.read<TaskBloc>()..add(const TasksRefreshed());
    final state = await bloc.stream
        .firstWhere((s) => s.loaded)
        .timeout(const Duration(seconds: 10), onTimeout: () => bloc.state);
    if (!mounted) return;
    final board = state.board;
    final mine = board.requests.any((t) => t.id == taskId);
    if (!mine && ![...board.jobs, ...board.offers].any((t) => t.id == taskId)) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailScreen(taskId: taskId, asTasker: !mine),
      ),
    );
  }

  /// A new offer within working hours takes over the screen.
  void _checkNewOffers(TaskBoard board) {
    final ids = {for (final t in board.offers) t.id};
    final seen = _seenOffers;
    _seenOffers = {...?seen, ...ids};
    if (seen == null) return;
    final fresh = board.offers.where((t) => t.alert && !seen.contains(t.id));
    if (fresh.firstOrNull case final offer?) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => TaskDetailScreen(taskId: offer.id, asTasker: true),
        ),
      );
    }
  }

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

    return MultiBlocListener(
      listeners: [
        BlocListener<TaskBloc, TaskState>(
          listenWhen: (before, after) => before.busy && !after.busy,
          listener: (context, state) {
            if (state.error case final error?) context.showError(error);
          },
        ),
        BlocListener<TaskBloc, TaskState>(
          listenWhen: (before, after) =>
              after.loaded && before.board != after.board,
          listener: (context, state) => _checkNewOffers(state.board),
        ),
        BlocListener<LocaleCubit, Locale>(
          listener: (context, _) => _registerDevice(),
        ),
      ],
      child: LocationReporter(
        mode: _trackingMode(auth.user, state.board),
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
      ),
    );
  }
}

/// Live location goes to the server during a job, so the customer can follow,
/// and for taskers who want offers near wherever they are.
Tracking _trackingMode(User user, TaskBoard board) {
  final onJob = board.jobs.any(
    (t) => t.status == TaskStatus.accepted || t.status == TaskStatus.inProgress,
  );
  if (onJob) return Tracking.always;
  final work = user.work;
  if (user.taskerStatus != TaskerStatus.approved || work == null) {
    return Tracking.off;
  }
  if (!work.followMe) return Tracking.off;
  return work.followInBackground ? Tracking.always : Tracking.whileOpen;
}

enum Tracking { off, whileOpen, always }

class LocationReporter extends StatefulWidget {
  const LocationReporter({super.key, required this.mode, required this.child});

  final Tracking mode;
  final Widget child;

  @override
  State<LocationReporter> createState() => _LocationReporterState();
}

class _LocationReporterState extends State<LocationReporter> {
  StreamSubscription<void>? _positions;

  /// Bumped on each restart, so a slow permission answer can't start a
  /// second stream.
  var _generation = 0;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(LocationReporter old) {
    super.didUpdateWidget(old);
    if (old.mode != widget.mode) _restart();
  }

  Future<void> _restart() async {
    final generation = ++_generation;
    await _positions?.cancel();
    _positions = null;
    if (!mounted) return;
    final locator = context.read<Locator?>();
    final mode = widget.mode;
    if (locator == null || mode == Tracking.off) return;
    if (!await locator.allow() || !mounted || generation != _generation) {
      return;
    }
    final auth = context.read<AuthRepository>();
    _positions = locator
        .watch(
          backgroundNotice: mode == Tracking.always
              ? context.l10n.sharingLocation
              : null,
        )
        .asyncMap((point) async {
          try {
            await auth.sendLocation(point);
          } on Failure {
            // The next position will try again.
          }
        })
        .listen(null, onError: (_) {});
  }

  @override
  void dispose() {
    _positions?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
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
                  builder: (_) => ApplicationScreen(user: user),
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
