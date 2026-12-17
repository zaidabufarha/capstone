import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/device.dart';
import '../../domain/phone.dart';
import '../../domain/place.dart';
import '../../domain/task_request.dart';
import '../../domain/tasker_application.dart';
import '../../domain/user.dart';
import '../bloc/auth_cubit.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../map_widgets.dart';
import '../widgets.dart';

/// A new application with ID photos or, for approved taskers, their work
/// settings. Starts from the last application when there is one.
class ApplicationScreen extends StatefulWidget {
  const ApplicationScreen({super.key, required this.user});

  final User user;

  @override
  State<ApplicationScreen> createState() => _ApplicationScreenState();
}

class _ApplicationScreenState extends State<ApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _editing = widget.user.taskerStatus == TaskerStatus.approved;
  late final _work = widget.user.work;
  late final _phone = TextEditingController(
    text: (_work?.contactPhone ?? widget.user.phone).replaceFirst('+962', '0'),
  );
  late final _notes = TextEditingController(text: _work?.notes);
  late final _days = {...?_work?.days};
  late final _categories = {...?_work?.categories};
  late var _from = _time(_work?.fromTime ?? '09:00');
  late var _to = _time(_work?.toTime ?? '17:00');
  late GeoPoint? _home = _work?.home;
  late var _followMe = _work?.followMe ?? false;
  late var _inBackground = _work?.followInBackground ?? false;
  late var _radius = (_work?.radiusKm ?? 10).toDouble();
  final _photos = <String, Uint8List>{};

  static TimeOfDay _time(String clock) {
    final [hour, minute] = clock.split(':').map(int.parse).toList();
    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void dispose() {
    _phone.dispose();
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
    if (_home == null && !_followMe) {
      context.showMessage(l10n.errorNoArea);
      return;
    }
    final work = TaskerApplication(
      contactPhone: normalizeJordanPhone(_phone.text)!,
      days: _days,
      fromTime: _clock(_from),
      toTime: _clock(_to),
      categories: _categories,
      home: _home,
      followMe: _followMe,
      followInBackground: _followMe && _inBackground,
      radiusKm: _radius.round(),
      notes: _notes.text.trim(),
    );
    final cubit = context.read<AuthCubit>();
    final String? error;
    if (_editing) {
      error = await cubit.updateWork(work);
    } else {
      final [front, back, selfie] = [
        for (final side in ['front', 'back', 'selfie']) _photos[side],
      ];
      if (front == null || back == null || selfie == null) {
        context.showMessage(l10n.addIdPhotos);
        return;
      }
      error = await cubit.applyAsTasker(work, (
        front: front,
        back: back,
        selfie: selfie,
      ));
    }
    if (!mounted) return;
    if (error != null) {
      context.showError(error);
    } else {
      context.showMessage(_editing ? l10n.saved : l10n.applicationSent);
      Navigator.of(context).pop();
    }
  }

  /// Asks for location access; false, with a message, if refused.
  Future<bool> _allowLocation() async {
    final locator = context.read<Locator?>();
    if (locator == null || await locator.allow()) return true;
    if (mounted) context.showMessage(context.l10n.locationNeeded);
    return false;
  }

  Future<void> _pickHome() async {
    if (!await _allowLocation() || !mounted) return;
    final picked = await Navigator.of(context).push<PickedPlace>(
      MaterialPageRoute(
        builder: (_) =>
            MapPickerScreen(title: context.l10n.homeArea, initial: _home),
      ),
    );
    if (picked != null) setState(() => _home = picked.point);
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

  Widget _photoTile(String side, String label) {
    final photo = _photos[side];
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final picked = await choosePhoto(context);
          if (picked != null) setState(() => _photos[side] = picked);
        },
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: photo != null
              ? Image.memory(photo, fit: BoxFit.cover)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_a_photo_outlined),
                    Text(label, textAlign: TextAlign.center),
                  ],
                ),
        ),
      ),
    );
  }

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
      appBar: AppBar(
        title: Text(_editing ? l10n.workSettings : l10n.becomeTasker),
      ),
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
        SectionTitle(l10n.workArea),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: Text(l10n.homeArea),
                subtitle: Text(_home == null ? l10n.notSet : l10n.pinSet),
                trailing: _home == null
                    ? const Icon(Icons.map_outlined)
                    : IconButton(
                        tooltip: l10n.remove,
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _home = null),
                      ),
                onTap: _pickHome,
              ),
              SwitchListTile(
                secondary: const Icon(Icons.near_me_outlined),
                title: Text(l10n.followMe),
                subtitle: Text(l10n.followMeHint),
                value: _followMe,
                onChanged: (on) async {
                  if (on && !await _allowLocation()) return;
                  setState(() => _followMe = on);
                },
              ),
              if (_followMe)
                SwitchListTile(
                  secondary: const Icon(Icons.lock_clock_outlined),
                  title: Text(l10n.followInBackground),
                  value: _inBackground,
                  onChanged: (on) => setState(() => _inBackground = on),
                ),
              ListTile(
                title: Text(l10n.radius(_radius.round())),
                subtitle: Slider(
                  min: 1,
                  max: 30,
                  divisions: 29,
                  value: _radius,
                  label: l10n.radius(_radius.round()),
                  onChanged: (value) => setState(() => _radius = value),
                ),
              ),
            ],
          ),
        ),
        if (!_editing) ...[
          SectionTitle(l10n.idPhotos),
          Text(l10n.idPhotosHint),
          Row(
            spacing: 8,
            children: [
              _photoTile('front', l10n.idFront),
              _photoTile('back', l10n.idBack),
              _photoTile('selfie', l10n.idSelfie),
            ],
          ),
        ],
        TextFormField(
          controller: _notes,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: l10n.optionalField(l10n.notesForAdmins),
          ),
        ),
        AsyncButton(
          label: _editing ? l10n.save : l10n.submitApplication,
          onPressed: _submit,
        ),
      ],
    );
  }
}
