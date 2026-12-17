import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/failure.dart';
import '../../domain/place.dart';
import '../../domain/task_repository.dart';
import '../../domain/task_request.dart';
import '../labels.dart';
import '../map_widgets.dart';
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
  List<Business>? _shops;
  Business? _business;
  final _shopText = TextEditingController();
  final _shopFocus = FocusNode();
  PickedPlace? _pickup;

  @override
  void initState() {
    super.initState();
    if (widget.category.hasBusiness) _loadShops();
  }

  Future<void> _loadShops() async {
    try {
      final all = await context.read<TaskRepository>().businesses();
      if (!mounted) return;
      setState(() {
        _shops = [
          for (final b in all)
            if (b.categories.contains(widget.category)) b,
        ];
      });
    } on Failure catch (failure) {
      if (mounted) context.showError(failure.code);
    }
  }

  void _pickShop(Business shop) {
    _shopText.text = shop.label(arabic: context.l10n.localeName == 'ar');
    setState(() => _business = shop);
  }

  Future<void> _pickPickup() async {
    final picked = await Navigator.of(context).push<PickedPlace>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          title: context.l10n.pickupLocation,
          initial: _pickup?.point,
        ),
      ),
    );
    if (picked != null) setState(() => _pickup = picked);
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _shopText.dispose();
    _shopFocus.dispose();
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
    if (widget.category.hasPickup && _pickup == null) {
      context.showMessage(context.l10n.choosePickup);
      return;
    }
    // The chosen time can pass while the form is still open.
    if (_preferredTime?.isBefore(DateTime.now()) ?? false) {
      _showPastTimeError();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewScreen(
          TaskDraft(
            category: widget.category,
            details: {
              for (final MapEntry(:key, :value) in _controllers.entries)
                if (value.text.trim().isNotEmpty) key: value.text.trim(),
            },
            preferredTime: _preferredTime,
            business: _business,
            pickup: _pickup?.point,
          ),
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
              if (widget.category.hasBusiness) ...[
                Autocomplete<Business>(
                  textEditingController: _shopText,
                  focusNode: _shopFocus,
                  displayStringForOption: (shop) =>
                      shop.label(arabic: l10n.localeName == 'ar'),
                  optionsBuilder: (typed) {
                    final query = typed.text.trim().toLowerCase();
                    return [
                      for (final shop in _shops ?? <Business>[])
                        if ([
                          shop.name,
                          shop.nameAr,
                          shop.branch,
                          shop.branchAr,
                        ].any((s) => s.toLowerCase().contains(query)))
                          shop,
                    ];
                  },
                  onSelected: _pickShop,
                  fieldViewBuilder: (context, controller, focus, submit) =>
                      TextFormField(
                        controller: controller,
                        focusNode: focus,
                        decoration: InputDecoration(
                          labelText: l10n.fieldPlace,
                          hintText: l10n.searchShops,
                          prefixIcon: const Icon(Icons.storefront_outlined),
                        ),
                        // Only listed shops: typing something else unpicks.
                        onChanged: (_) {
                          if (_business != null) {
                            setState(() => _business = null);
                          }
                        },
                        validator: (_) =>
                            _business == null ? l10n.chooseFromList : null,
                      ),
                ),
                if (_shops case final shops?)
                  ShopMap(shops: shops, onPicked: _pickShop),
              ],
              if (widget.category.hasPickup)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.home_outlined),
                    title: Text(l10n.pickupLocation),
                    subtitle: Text(switch (_pickup) {
                      null => l10n.choosePickup,
                      (address: '', point: _) => l10n.pinSet,
                      (:final address, point: _) => address,
                    }),
                    trailing: const Icon(Icons.map_outlined),
                    onTap: _pickPickup,
                  ),
                ),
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
