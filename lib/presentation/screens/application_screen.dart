import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/phone.dart';
import '../../domain/task_request.dart';
import '../../domain/tasker_application.dart';
import '../bloc/auth_cubit.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';

class ApplicationScreen extends StatefulWidget {
  const ApplicationScreen({super.key, required this.phone});

  final String phone;

  @override
  State<ApplicationScreen> createState() => _ApplicationScreenState();
}

class _ApplicationScreenState extends State<ApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(
    text: widget.phone.replaceFirst('+962', '0'),
  );
  final _areas = TextEditingController();
  final _notes = TextEditingController();
  final _days = <Weekday>{};
  final _categories = <TaskCategory>{};
  var _from = const TimeOfDay(hour: 9, minute: 0);
  var _to = const TimeOfDay(hour: 17, minute: 0);

  @override
  void dispose() {
    _phone.dispose();
    _areas.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _clock(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    if (_days.isEmpty || _categories.isEmpty) {
      context.showMessage(l10n.selectAtLeastOne);
      return;
    }
    final error = await context.read<AuthCubit>().applyAsTasker(
      TaskerApplication(
        contactPhone: normalizeJordanPhone(_phone.text)!,
        days: _days,
        fromTime: _clock(_from),
        toTime: _clock(_to),
        categories: _categories,
        areas: _areas.text.trim(),
        notes: _notes.text.trim(),
      ),
    );
    if (!mounted) return;
    if (error != null) {
      context.showError(error);
    } else {
      context.showMessage(l10n.applicationSent);
      Navigator.of(context).pop();
    }
  }

  Widget _timeButton(
    String label,
    TimeOfDay value,
    ValueChanged<TimeOfDay> onPicked,
  ) => Expanded(
    child: OutlinedButton(
      onPressed: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: value,
        );
        if (picked != null && mounted) setState(() => onPicked(picked));
      },
      child: Text(
        '$label: ${MaterialLocalizations.of(context).formatTimeOfDay(value)}',
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget chips<T>(List<T> all, Set<T> chosen, String Function(T) label) =>
        Wrap(
          spacing: 8,
          children: [
            for (final value in all)
              FilterChip(
                label: Text(label(value)),
                selected: chosen.contains(value),
                onSelected: (on) => setState(
                  () => on ? chosen.add(value) : chosen.remove(value),
                ),
              ),
          ],
        );

    return FormPage(
      formKey: _formKey,
      appBar: AppBar(title: Text(l10n.becomeTasker)),
      children: [
        PhoneField(controller: _phone, label: l10n.contactPhone),
        SectionTitle(l10n.availableDays),
        chips(Weekday.values, _days, l10n.weekdayName),
        Row(
          spacing: 12,
          children: [
            _timeButton(l10n.fromTime, _from, (time) => _from = time),
            _timeButton(l10n.toTime, _to, (time) => _to = time),
          ],
        ),
        SectionTitle(l10n.taskTypes),
        chips(TaskCategory.values, _categories, l10n.categoryName),
        TextFormField(
          controller: _areas,
          maxLength: 200,
          decoration: InputDecoration(
            labelText: l10n.areas,
            hintText: l10n.areasHint,
          ),
          validator: (value) =>
              (value?.trim().isEmpty ?? true) ? l10n.requiredField : null,
        ),
        TextFormField(
          controller: _notes,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: l10n.optionalField(l10n.fieldNotes),
          ),
        ),
        AsyncButton(label: l10n.submitApplication, onPressed: _submit),
      ],
    );
  }
}
