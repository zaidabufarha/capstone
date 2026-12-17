import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/admin_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/device.dart';
import '../domain/task_repository.dart';
import '../domain/user.dart';
import '../l10n/app_localizations.dart';
import 'bloc/admin_cubit.dart';
import 'bloc/auth_cubit.dart';
import 'bloc/locale_cubit.dart';
import 'bloc/task_bloc.dart';
import 'labels.dart';
import 'screens/admin_screen.dart';
import 'screens/auth_screens.dart';
import 'screens/home_screen.dart';
import 'screens/settings_view.dart';
import 'theme.dart';

class App extends StatelessWidget {
  const App({
    super.key,
    required this.auth,
    required this.tasks,
    required this.admin,
    required this.language,
    this.onLanguageChanged,
    this.locator,
    this.push,
    this.pickPhoto,
  });

  final AuthRepository auth;
  final TaskRepository tasks;
  final AdminRepository admin;

  /// Phone features; null where unavailable, as in tests.
  final Locator? locator;
  final PushNotifications? push;
  final PhotoPicker? pickPhoto;
  final String language;
  final void Function(String code)? onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: auth),
        RepositoryProvider.value(value: tasks),
        RepositoryProvider.value(value: admin),
        RepositoryProvider<Locator?>.value(value: locator),
        RepositoryProvider<PushNotifications?>.value(value: push),
        RepositoryProvider<PhotoPicker?>.value(value: pickPhoto),
      ],
      child: _blocs(),
    );
  }

  Widget _blocs() {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit(auth)..restore()),
        BlocProvider(
          create: (_) =>
              LocaleCubit(Locale(language), onChanged: onLanguageChanged),
        ),
      ],
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => BlocBuilder<AuthCubit, AuthState>(
          buildWhen: (before, after) => _session(before) != _session(after),
          builder: (context, state) =>
              _signedInScope(state, _app(locale, state)),
        ),
      ),
    );
  }

  /// Changes on login and logout, which throws away every open screen and all
  /// data belonging to the previous account.
  static String _session(AuthState state) => switch (state) {
    SignedIn(:final user) => user.id,
    _ => '${state.runtimeType}',
  };

  Widget _signedInScope(AuthState state, Widget child) {
    if (state is! SignedIn) return child;
    final key = ValueKey('data-${state.user.id}');
    return switch (state.user.role) {
      Role.admin => BlocProvider(
        key: key,
        create: (_) => AdminCubit(admin),
        child: child,
      ),
      _ => BlocProvider(key: key, create: (_) => TaskBloc(tasks), child: child),
    };
  }

  Widget _app(Locale locale, AuthState state) => MaterialApp(
    key: ValueKey(_session(state)),
    onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    locale: locale,
    // Not AppLocalizations.localizationsDelegates: it still points at the
    // deprecated Material localizations inside the Flutter SDK.
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: switch (state) {
      AuthLoading() => const ConnectingScreen(failed: false),
      AuthUnreachable() => const ConnectingScreen(failed: true),
      SignedOut() => const LoginScreen(),
      SignedIn(:final user) => switch (user.role) {
        Role.admin => const AdminScreen(),
        Role.user => const HomeScreen(),
        Role.partner => const _PartnerScreen(),
      },
    },
  );
}

class _PartnerScreen extends StatelessWidget {
  const _PartnerScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.appName)),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(context.l10n.partnerNoInterface),
        ),
        const Expanded(child: SettingsView()),
      ],
    ),
  );
}
