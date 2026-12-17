import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/device.dart';
import '../domain/phone.dart';
import 'labels.dart';

/// Calls [onTick] now and every [every], only while the app is on screen.
class Poller extends StatefulWidget {
  const Poller({
    super.key,
    required this.onTick,
    required this.child,
    this.every = const Duration(seconds: 5),
  });

  final VoidCallback onTick;
  final Widget child;
  final Duration every;

  @override
  State<Poller> createState() => _PollerState();
}

class _PollerState extends State<Poller> {
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _start, onHide: _stop);
    _start();
  }

  void _start() {
    _stop();
    widget.onTick();
    _timer = Timer.periodic(widget.every, (_) => widget.onTick());
  }

  void _stop() => _timer?.cancel();

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A button that shows a spinner and ignores taps while [onPressed] runs.
class AsyncButton extends StatefulWidget {
  const AsyncButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final String label;
  final Future<void> Function()? onPressed;
  final Color? color;

  @override
  State<AsyncButton> createState() => _AsyncButtonState();
}

class _AsyncButtonState extends State<AsyncButton> {
  var _running = false;

  Future<void> _run() async {
    setState(() => _running = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton(
    style: widget.color == null
        ? null
        : FilledButton.styleFrom(backgroundColor: widget.color),
    onPressed: _running || widget.onPressed == null ? null : _run,
    child: _running ? const ButtonSpinner() : Text(widget.label),
  );
}

class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.phone,
    autofillHints: const [AutofillHints.telephoneNumber],
    // Numbers read left to right in Arabic too.
    textDirection: TextDirection.ltr,
    textAlign: Directionality.of(context) == TextDirection.rtl
        ? TextAlign.right
        : TextAlign.left,
    decoration: InputDecoration(labelText: label, hintText: '07XXXXXXXX'),
    validator: (value) => normalizeJordanPhone(value ?? '') == null
        ? context.l10n.invalidPhone
        : null,
  );
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
  });

  final TextEditingController controller;
  final String label;

  /// Defaults to just requiring a value, for existing passwords.
  final FormFieldValidator<String>? validator;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  var _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _hidden,
    maxLines: 1,
    decoration: InputDecoration(
      labelText: widget.label,
      suffixIcon: IconButton(
        tooltip: context.l10n.showPassword,
        icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    ),
    validator:
        widget.validator ??
        (value) => (value?.isEmpty ?? true) ? context.l10n.requiredField : null,
  );
}

String? validateNewPassword(BuildContext context, String? value) =>
    (value?.length ?? 0) < 8 ? context.l10n.shortPassword : null;

/// A scrollable, validated column of form controls.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.formKey,
    required this.children,
    this.appBar,
  });

  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: appBar,
    body: SafeArea(
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          // Room at the end so a snack bar never covers the last button.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: children,
          ),
        ),
      ),
    ),
  );
}

/// Asks before something that cannot be undone.
Future<bool> confirmAction(
  BuildContext context,
  String question,
  String action,
) async {
  final back = context.l10n.goBack;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      content: Text(question),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(back),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Asks camera or gallery, then returns the shrunk photo, or null.
Future<Uint8List?> choosePhoto(BuildContext context) async {
  final picker = context.read<PhotoPicker?>();
  if (picker == null) return null;
  final l10n = context.l10n;
  final camera = await showDialog<bool>(
    context: context,
    builder: (dialog) => SimpleDialog(
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l10n.takePhoto),
          ),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l10n.choosePhoto),
          ),
        ),
      ],
    ),
  );
  return camera == null ? null : picker(camera: camera);
}

/// Loads a stored photo once and shows it; a tap opens it full screen.
class StoredPhoto extends StatefulWidget {
  const StoredPhoto({super.key, required this.load, this.size = 160});

  final Future<Uint8List> Function() load;
  final double size;

  @override
  State<StoredPhoto> createState() => _StoredPhotoState();
}

class _StoredPhotoState extends State<StoredPhoto> {
  late final _bytes = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _bytes,
    builder: (context, snapshot) => SizedBox.square(
      dimension: widget.size,
      child: switch (snapshot.data) {
        final bytes? => GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => Dialog.fullscreen(
              child: Stack(
                children: [
                  InteractiveViewer(
                    child: Center(child: Image.memory(bytes)),
                  ),
                  const SafeArea(child: CloseButton()),
                ],
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(bytes, fit: BoxFit.cover),
          ),
        ),
        null when snapshot.hasError => const Icon(Icons.broken_image_outlined),
        null => const Center(child: CircularProgressIndicator()),
      },
    ),
  );
}
