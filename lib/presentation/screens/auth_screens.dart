import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/phone.dart';
import '../bloc/auth_cubit.dart';
import '../bloc/locale_cubit.dart';
import '../form_widgets.dart';
import '../labels.dart';

/// Shown while checking a saved session, and when the server cannot be reached.
class ConnectingScreen extends StatelessWidget {
  const ConnectingScreen({super.key, required this.failed});

  final bool failed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.read<AuthCubit>();
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              if (!failed) const CircularProgressIndicator(),
              Text(
                failed ? l10n.cantConnect : l10n.connecting,
                textAlign: TextAlign.center,
              ),
              if (failed) ...[
                FilledButton(onPressed: auth.restore, child: Text(l10n.retry)),
                TextButton(onPressed: auth.logout, child: Text(l10n.logOut)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final error = await context.read<AuthCubit>().login(
      normalizeJordanPhone(_phone.text)!,
      _password.text,
    );
    if (error != null && mounted) context.showError(error);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormPage(
      formKey: _formKey,
      appBar: AppBar(
        actions: [
          TextButton.icon(
            onPressed: context.read<LocaleCubit>().toggle,
            icon: const Icon(Icons.language),
            label: Text(l10n.switchLanguage),
          ),
          const SizedBox(width: 8),
        ],
      ),
      children: [
        Text(
          l10n.appName,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 16),
        PhoneField(controller: _phone, label: l10n.phoneNumber),
        PasswordField(controller: _password, label: l10n.password),
        AsyncButton(label: l10n.logIn, onPressed: _submit),
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
          ),
          child: Text(l10n.createAccount),
        ),
      ],
    );
  }
}

/// Two steps: account details, then the code "sent" to the phone.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _otp = TextEditingController();
  var _codeSent = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthCubit>();
    final phone = normalizeJordanPhone(_phone.text)!;
    final error = _codeSent
        ? await auth.register(
            name: _name.text.trim(),
            phone: phone,
            password: _password.text,
            otp: _otp.text.trim(),
          )
        : await auth.requestOtp(phone);
    if (!mounted) return;
    if (error != null) {
      context.showError(error);
    } else if (!_codeSent) {
      setState(() => _codeSent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String? required(String? value) =>
        (value?.trim().isEmpty ?? true) ? l10n.requiredField : null;

    return FormPage(
      formKey: _formKey,
      appBar: AppBar(title: Text(l10n.createAccount)),
      children: [
        // Hidden rather than removed, so their values stay put.
        Offstage(
          offstage: _codeSent,
          child: Column(
            spacing: 14,
            children: [
              TextFormField(
                controller: _name,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l10n.fullName),
                validator: required,
              ),
              PhoneField(controller: _phone, label: l10n.phoneNumber),
              PasswordField(
                controller: _password,
                label: l10n.password,
                validator: (value) => validateNewPassword(context, value),
              ),
            ],
          ),
        ),
        if (_codeSent) ...[
          TextFormField(
            controller: _otp,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.verificationCode),
            validator: required,
          ),
          Text(l10n.demoCode),
        ],
        AsyncButton(
          key: ValueKey(_codeSent),
          label: _codeSent ? l10n.createAccount : l10n.sendCode,
          onPressed: _submit,
        ),
        if (_codeSent)
          TextButton(
            onPressed: () => setState(() {
              _codeSent = false;
              _otp.clear();
            }),
            child: Text(l10n.changeDetails),
          ),
      ],
    );
  }
}
