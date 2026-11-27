import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'data/api_admin_repository.dart';
import 'data/api_auth_repository.dart';
import 'data/api_client.dart';
import 'data/api_task_repository.dart';
import 'data/local_store.dart';
import 'presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Western digits in Arabic dates, matching the prices and times.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);

  const store = LocalStore();
  final language =
      await store.readLanguage() ??
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  final api = ApiClient(store);

  runApp(
    App(
      auth: ApiAuthRepository(api),
      tasks: ApiTaskRepository(api),
      admin: ApiAdminRepository(api),
      language: language == 'ar' ? 'ar' : 'en',
      onLanguageChanged: store.writeLanguage,
    ),
  );
}
