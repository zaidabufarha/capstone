import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'data/api_admin_repository.dart';
import 'data/api_auth_repository.dart';
import 'data/api_client.dart';
import 'data/api_task_repository.dart';
import 'data/device_services.dart';
import 'data/local_store.dart';
import 'domain/device.dart';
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

  // Builds without android/app/google-services.json run without push.
  PushNotifications? push;
  try {
    await Firebase.initializeApp();
    push = FirebasePush();
  } catch (error) {
    debugPrint('Push notifications off: $error');
  }

  // An empty DSN, the default, turns Sentry off.
  await SentryFlutter.init(
    (options) => options
      ..dsn = const String.fromEnvironment('SENTRY_DSN')
      // Every trace while developing, a tenth from real users.
      ..tracesSampleRate = kDebugMode ? 1.0 : 0.1,
    appRunner: () => runApp(
      App(
        auth: ApiAuthRepository(api),
        tasks: ApiTaskRepository(api),
        admin: ApiAdminRepository(api),
        language: language == 'ar' ? 'ar' : 'en',
        onLanguageChanged: store.writeLanguage,
        locator: const GeolocatorLocator(),
        push: push,
        pickPhoto: pickPhoto,
      ),
    ),
  );
}
