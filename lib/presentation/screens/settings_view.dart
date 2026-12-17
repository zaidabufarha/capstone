import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/user.dart';
import '../bloc/auth_cubit.dart';
import '../bloc/locale_cubit.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';
import 'application_screen.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<AuthCubit>().state;
    if (state is! SignedIn) return const SizedBox.shrink();
    final user = state.user;
    final error = Theme.of(context).colorScheme.error;
    void open(Widget screen) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => screen));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(user.name),
                subtitle: Text(user.phone, textDirection: TextDirection.ltr),
                trailing: IconButton(
                  tooltip: l10n.editName,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => _NameDialog(user.name),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(l10n.changePassword),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(const _ChangePasswordScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(l10n.language),
                trailing: Text(l10n.switchLanguage),
                onTap: context.read<LocaleCubit>().toggle,
              ),
            ],
          ),
        ),
        if (user.role == Role.user) ...[
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                RatingLine(l10n.asCustomer, user.ratings.asCustomer),
                if (user.taskerStatus == TaskerStatus.approved) ...[
                  RatingLine(l10n.asTasker, user.ratings.asTasker),
                  ListTile(
                    leading: const Icon(Icons.tune),
                    title: Text(l10n.workSettings),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(ApplicationScreen(user: user)),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: context.read<AuthCubit>().logout,
          icon: const Icon(Icons.logout),
          label: Text(l10n.logOut),
        ),
        if (user.role != Role.admin) ...[
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: error),
            onPressed: () => open(const _DeleteAccountScreen()),
            child: Text(l10n.deleteAccount),
          ),
        ],
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.name);

  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      context.showMessage(context.l10n.requiredField);
      return;
    }
    final error = await context.read<AuthCubit>().updateName(_name.text.trim());
    if (!mounted) return;
    if (error != null) {
      context.showError(error);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.editName),
      content: SizedBox(
        width: double.maxFinite,
        child: TextField(
          controller: _name,
          maxLength: 60,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.fullName),
        ),
      ),
      actions: [
        AsyncButton(label: l10n.save, onPressed: _save),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}

class _ChangePasswordScreen extends StatefulWidget {
  const _ChangePasswordScreen();

  @override
  State<_ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<_ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final error = await context.read<AuthCubit>().changePassword(
      _current.text,
      _next.text,
    );
    if (!mounted) return;
    if (error != null) {
      context.showError(error);
    } else {
      context.showMessage(context.l10n.passwordChanged);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormPage(
      formKey: _formKey,
      appBar: AppBar(title: Text(l10n.changePassword)),
      children: [
        PasswordField(controller: _current, label: l10n.currentPassword),
        PasswordField(
          controller: _next,
          label: l10n.newPassword,
          validator: (value) => validateNewPassword(context, value),
        ),
        PasswordField(
          controller: _repeat,
          label: l10n.confirmPassword,
          validator: (value) =>
              value == _next.text ? null : l10n.passwordsDontMatch,
        ),
        AsyncButton(label: l10n.save, onPressed: _submit),
      ],
    );
  }
}

class _DeleteAccountScreen extends StatefulWidget {
  const _DeleteAccountScreen();

  @override
  State<_DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<_DeleteAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // Success signs out, which replaces every screen.
    final error = await context.read<AuthCubit>().deleteAccount(_password.text);
    if (error != null && mounted) context.showError(error);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormPage(
      formKey: _formKey,
      appBar: AppBar(title: Text(l10n.deleteAccount)),
      children: [
        Text(l10n.deleteAccountWarning),
        PasswordField(controller: _password, label: l10n.password),
        AsyncButton(
          label: l10n.deleteAccount,
          color: Theme.of(context).colorScheme.error,
          onPressed: _submit,
        ),
      ],
    );
  }
}
