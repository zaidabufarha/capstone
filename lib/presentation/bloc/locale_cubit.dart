import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';

class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(super.initialLocale);

  void toggle() => emit(Locale(state.languageCode == 'ar' ? 'en' : 'ar'));
}
