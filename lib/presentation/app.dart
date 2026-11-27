import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/task_repository.dart';
import '../l10n/app_localizations.dart';
import 'bloc/locale_cubit.dart';
import 'bloc/task_bloc.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

class App extends StatelessWidget {
  const App({super.key, required this.repository});

  final TaskRepository repository;

  @override
  Widget build(BuildContext context) {
    final deviceLanguage =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => TaskBloc(repository)),
        BlocProvider(
          create: (_) =>
              LocaleCubit(Locale(deviceLanguage == 'ar' ? 'ar' : 'en')),
        ),
      ],
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp(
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
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
