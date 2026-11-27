import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';

class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(super.initialLocale, {this.onChanged});

  /// Called with the new language code, so it can be remembered.
  final void Function(String code)? onChanged;

  void toggle() {
    final code = state.languageCode == 'ar' ? 'en' : 'ar';
    emit(Locale(code));
    onChanged?.call(code);
  }
}
