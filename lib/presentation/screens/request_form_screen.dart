import 'package:material_ui/material_ui.dart';

import '../../domain/task_request.dart';
import '../labels.dart';
import '../widgets.dart';
import 'review_screen.dart';

class RequestFormScreen extends StatefulWidget {
  const RequestFormScreen({super.key, required this.category});

  final TaskCategory category;

  @override
  State<RequestFormScreen> createState() => _RequestFormScreenState();
}

class _RequestFormScreenState extends State<RequestFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _controllers = {
    for (final field in widget.category.fields) field: TextEditingController(),
  };
  DateTime? _preferredTime;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _preferredTime ?? now,
      firstDate: DateUtils.dateOnly(now),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _preferredTime ?? now.add(const Duration(hours: 1)),
      ),
    );
    if (time == null || !mounted) return;
    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (picked.isBefore(DateTime.now())) {
      _showPastTimeError();
      return;
    }
    setState(() => _preferredTime = picked);
  }

  void _showPastTimeError() =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.timeInPast)));

  void _continue() {
    if (!_formKey.currentState!.validate()) return;
    // The chosen time can pass while the form is still open.
    if (_preferredTime?.isBefore(DateTime.now()) ?? false) {
      _showPastTimeError();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewScreen(
          category: widget.category,
          details: {
            for (final MapEntry(:key, :value) in _controllers.entries)
              if (value.text.trim().isNotEmpty) key: value.text.trim(),
          },
          preferredTime: _preferredTime,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const longFields = {
      TaskField.problem,
      TaskField.instructions,
      TaskField.notes,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.categoryName(widget.category))),
      body: Form(
        key: _formKey,
        // Not a ListView: off-screen fields must stay mounted to be validated.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              for (final MapEntry(key: field, value: controller)
                  in _controllers.entries)
                TextFormField(
                  key: ValueKey(field),
                  controller: controller,
                  minLines: longFields.contains(field) ? 3 : 1,
                  maxLines: longFields.contains(field) ? 6 : 2,
                  maxLength: field == TaskField.title ? 60 : null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: field.isRequired
                        ? l10n.fieldLabel(field)
                        : l10n.optionalField(l10n.fieldLabel(field)),
                  ),
                  validator: (value) =>
                      field.isRequired && (value?.trim().isEmpty ?? true)
                      ? l10n.requiredField
                      : null,
                ),
              SectionTitle(l10n.preferredTime),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(l10n.asSoonAsPossible),
                  ),
                  ButtonSegment(value: true, label: Text(l10n.schedule)),
                ],
                selected: {_preferredTime != null},
                onSelectionChanged: (selection) {
                  if (selection.single) {
                    _pickTime();
                  } else {
                    setState(() => _preferredTime = null);
                  }
                },
              ),
              if (_preferredTime case final time?)
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.edit_calendar),
                  label: Text(context.formatDateTime(time)),
                ),
              FilledButton(
                onPressed: _continue,
                child: Text(l10n.reviewButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
