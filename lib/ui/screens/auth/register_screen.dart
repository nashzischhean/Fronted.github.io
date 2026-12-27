import 'package:flutter/material.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/network/api_client.dart';
import '../../../state/app_scope.dart';
import '../../widgets/language_switch.dart';

/// Job Seeker registration screen (`role = job_seeker`).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.initialRole = 'job_seeker'});

  final String initialRole;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  late String _accountRole;

  @override
  void initState() {
    super.initState();
    _accountRole = widget.initialRole;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _companyNameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final state = AppScope.of(context);
    try {
      await state.register(
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        password: _passwordController.text,
        passwordConfirmation: _confirmController.text,
        role: _accountRole,
        companyName: _companyNameController.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.friendlyMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    return Scaffold(
      appBar: AppBar(
        actions: [LanguageSwitch()],
        title: Text(
          tr(
            _accountRole == 'employer'
                ? 'Create Employer Account'
                : 'Create Job Seeker Account',
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      tr(
                        _accountRole == 'employer'
                            ? 'Reach qualified candidates across Cambodia'
                            : 'Start your career search in Cambodia',
                      ),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 18),
                    DropdownButtonFormField<String>(
                      initialValue: _accountRole,
                      decoration: InputDecoration(
                        labelText: tr('Account type'),
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'job_seeker',
                          child: Text(tr('Job seeker')),
                        ),
                        if (!state.isDemoMode)
                          DropdownMenuItem(
                            value: 'employer',
                            child: Text(tr('Employer')),
                          ),
                      ],
                      onChanged: state.isBusy
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _accountRole = value);
                              }
                            },
                    ),
                    if (state.isDemoMode)
                      Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            tr('Employer accounts require Live API mode.'),
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    if (_accountRole == 'employer') ...[
                      SizedBox(height: 14),
                      TextFormField(
                        controller: _companyNameController,
                        maxLength: 255,
                        decoration: InputDecoration(
                          labelText: tr('Company name'),
                          prefixIcon: Icon(Icons.business_outlined),
                        ),
                        validator: (value) =>
                            _accountRole == 'employer' &&
                                (value == null || value.trim().isEmpty)
                            ? tr('Enter your company name.')
                            : null,
                      ),
                    ],
                    SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: tr('Full Name'),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? tr('Enter your full name')
                          : null,
                    ),
                    SizedBox(height: 14),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: tr('Email Address'),
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? tr('Enter a valid email address')
                          : null,
                    ),
                    SizedBox(height: 14),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: tr('Phone Number (Optional)'),
                        hintText: tr('012 345 678'),
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Password'),
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (v) => (v == null || v.length < 8)
                          ? tr('Use at least 8 characters')
                          : null,
                    ),
                    SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Confirm Password'),
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (v) => v != _passwordController.text
                          ? tr('Passwords do not match')
                          : null,
                    ),
                    SizedBox(height: 22),
                    FilledButton(
                      onPressed: state.isBusy ? null : _submit,
                      child: state.isBusy
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(tr('Register')),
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
