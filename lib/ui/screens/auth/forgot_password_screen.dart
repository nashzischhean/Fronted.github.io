import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/job_connect_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/app_scope.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.email});

  final String email;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static final _testInbox = Uri.parse('http://127.0.0.1:8025/');
  static final _codeFormat = RegExp(r'^[a-f0-9]{64}$');

  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _enterCode = false;
  bool _localDelivery = false;
  bool _showInboxAddress = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;
  Timer? _cooldown;

  // The email can wrap the broker token onto multiple lines when copied.
  String get _token => _code.text.replaceAll(RegExp(r'\s'), '').toLowerCase();

  Future<void> _openTestInbox() async {
    try {
      if (await launchUrl(_testInbox, mode: LaunchMode.externalApplication)) {
        return;
      }
    } on PlatformException {
      // Show the address if the device cannot open a browser.
    }
    if (mounted) setState(() => _showInboxAddress = true);
  }

  @override
  void dispose() {
    _cooldown?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit({bool resend = false}) async {
    if (_busy || (!resend && !_form.currentState!.validate())) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = AppScope.of(context);
    try {
      if (!_enterCode || resend) {
        final delivery = await state.requestPasswordReset(_email.text);
        if (!mounted) return;
        _cooldown?.cancel();
        _cooldown = Timer(const Duration(minutes: 1), () {
          if (mounted) setState(() => _cooldown = null);
        });
        _code.clear();
        setState(() {
          _enterCode = true;
          _localDelivery = kDebugMode && delivery == ResetDelivery.mailpit;
          final host = Uri.tryParse(state.baseUrl)?.host;
          _showInboxAddress = host != '127.0.0.1' && host != 'localhost';
        });
      } else {
        await state.resetPassword(
          email: _email.text,
          token: _token,
          password: _password.text,
          passwordConfirmation: _confirmation.text,
        );
        if (mounted) Navigator.pop(context, _email.text.trim());
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.friendlyMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Reset password'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          _enterCode
                              ? Icons.mark_email_read_outlined
                              : Icons.lock_reset_rounded,
                          size: 44,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          tr(
                            !_enterCode
                                ? 'Enter the email you use to sign in. We’ll send a single-use reset code.'
                                : _localDelivery
                                ? 'Open the test inbox on your computer. If this address is registered, copy the 64-character code from the newest JobConnect email.'
                                : 'If this address is registered, copy the 64-character code from the newest JobConnect email. It expires in 60 minutes.',
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (_localDelivery) ...[
                          const SizedBox(height: 10),
                          if (_showInboxAddress)
                            SelectableText(
                              _testInbox.toString(),
                              textAlign: TextAlign.center,
                            )
                          else
                            TextButton.icon(
                              onPressed: _openTestInbox,
                              icon: const Icon(Icons.open_in_new, size: 18),
                              label: Text(tr('Open test inbox')),
                            ),
                        ],
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _email,
                          readOnly: _enterCode || _busy,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: tr('Email Address'),
                            prefixIcon: const Icon(
                              Icons.alternate_email_rounded,
                            ),
                            suffixIcon: _enterCode
                                ? IconButton(
                                    tooltip: tr('Change email'),
                                    onPressed: _busy
                                        ? null
                                        : () {
                                            _cooldown?.cancel();
                                            _code.clear();
                                            _password.clear();
                                            _confirmation.clear();
                                            setState(() {
                                              _cooldown = null;
                                              _localDelivery = false;
                                              _error = null;
                                              _enterCode = false;
                                              _hidePassword = true;
                                            });
                                          },
                                    icon: const Icon(Icons.edit_outlined),
                                  )
                                : null,
                          ),
                          validator: (value) =>
                              value == null || !value.trim().contains('@')
                              ? tr('Please enter a valid email address')
                              : null,
                        ),
                        if (_enterCode) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _code,
                            readOnly: _busy,
                            obscureText: true,
                            autovalidateMode:
                                AutovalidateMode.onUserInteractionIfError,
                            autocorrect: false,
                            enableSuggestions: false,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: tr('Reset code'),
                              prefixIcon: const Icon(Icons.key_outlined),
                              errorMaxLines: 3,
                            ),
                            onChanged: (_) {
                              if (_error != null) setState(() => _error = null);
                            },
                            validator: (_) => _codeFormat.hasMatch(_token)
                                ? null
                                : tr(
                                    'Paste the full 64-character code from the email.',
                                  ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            readOnly: _busy,
                            obscureText: _hidePassword,
                            autocorrect: false,
                            enableSuggestions: false,
                            autofillHints: const [AutofillHints.newPassword],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: tr('New password'),
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: tr(
                                  _hidePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                ),
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (value) =>
                                value == null || value.length < 8
                                ? tr('Password must be at least 8 characters')
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmation,
                            readOnly: _busy,
                            obscureText: _hidePassword,
                            autocorrect: false,
                            enableSuggestions: false,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: InputDecoration(
                              labelText: tr('Confirm Password'),
                              prefixIcon: const Icon(Icons.lock_outline),
                            ),
                            validator: (value) => value != _password.text
                                ? tr('Passwords do not match')
                                : null,
                            onFieldSubmitted: (_) => _submit(),
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: _busy ? null : () => _submit(),
                          child: Text(
                            tr(
                              _busy
                                  ? 'Loading…'
                                  : _enterCode
                                  ? 'Reset password'
                                  : 'Send reset code',
                            ),
                          ),
                        ),
                        if (_enterCode)
                          TextButton(
                            onPressed: _busy || _cooldown != null
                                ? null
                                : () => _submit(resend: true),
                            child: Text(
                              tr(
                                _cooldown == null
                                    ? 'Resend code'
                                    : 'You can resend the code in a minute.',
                              ),
                            ),
                          )
                        else
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () {
                                    if (_form.currentState!.validate()) {
                                      setState(() {
                                        _enterCode = true;
                                        _error = null;
                                      });
                                    }
                                  },
                            child: Text(tr('I already have a code')),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
