import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import 'auth_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});

  final AuthController auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _registering = false;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final email = _email.text.trim();
    try {
      if (_registering) {
        await widget.auth.register(email, _password.text, _name.text.trim());
      } else {
        await widget.auth.signIn(email, _password.text);
      }
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.errAuthFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.auto_stories_rounded,
                      size: 64,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l.appTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 32),
                    if (_registering) ...[
                      TextFormField(
                        key: const Key('nameField'),
                        controller: _name,
                        decoration: InputDecoration(labelText: l.displayName),
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? l.errNameRequired
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      key: const Key('emailField'),
                      controller: _email,
                      decoration: InputDecoration(labelText: l.email),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      validator: (v) => _emailPattern.hasMatch(v?.trim() ?? '')
                          ? null
                          : l.errEmailInvalid,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('passwordField'),
                      controller: _password,
                      decoration: InputDecoration(labelText: l.password),
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      validator: (v) =>
                          (v ?? '').length < 8 ? l.errPasswordShort : null,
                    ),
                    const SizedBox(height: 24),
                    ListenableBuilder(
                      listenable: widget.auth,
                      builder: (context, _) => FilledButton(
                        key: const Key('submitButton'),
                        onPressed: widget.auth.busy ? null : _submit,
                        child: Text(_registering ? l.register : l.login),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _registering = !_registering),
                      child: Text(_registering ? l.haveAccount : l.noAccount),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.devAuthNotice,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
