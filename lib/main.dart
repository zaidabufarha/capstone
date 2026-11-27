import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'data/in_memory_task_repository.dart';
import 'presentation/app.dart';

void main() {
  // Western digits in Arabic dates, matching the prices and times.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  runApp(App(repository: InMemoryTaskRepository()));
}
