import 'package:flutter/material.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../state/app_scope.dart';
import '../../widgets/language_switch.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

/// Job Seeker sign-in screen.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _forgotPassword() async {
    if (AppScope.of(context).isDemoMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Switch to Live API to reset your password.')),
        ),
      );
      return;
    }
    final email = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ForgotPasswordScreen(email: _emailController.text.trim()),
      ),
    );
    if (!mounted || email == null) return;
    _formKey.currentState?.reset();
    _emailController.text = email;
    _passwordController.clear();
    setState(() => _obscurePassword = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr('Password updated. Sign in with your new password.')),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final state = AppScope.of(context);
    try {
      await state.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.friendlyMessage)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Sign in failed: $e'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final compact = MediaQuery.sizeOf(context).height < 720;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF7FAFF), Color(0xFFF0F5FF), Color(0xFFF7F8FC)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -112,
              right: -86,
              child: _SoftOrb(color: AppTheme.primary.withValues(alpha: 0.07)),
            ),
            Positioned(
              bottom: -145,
              left: -115,
              child: _SoftOrb(color: AppTheme.accent.withValues(alpha: 0.055)),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, _) => Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: compact ? 12 : 24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [const LanguageSwitch()],
                          ),
                          SizedBox(height: compact ? 4 : 12),
                          Center(
                            child: Container(
                              width: compact ? 112 : 128,
                              height: compact ? 112 : 128,
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    blurRadius: 30,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Image.asset(
                                  'assets/images/jobconnect_logo.png',
                                  fit: BoxFit.contain,
                                  semanticLabel: 'JobConnect Cambodia logo',
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 16 : 20),
                          Text(
                            tr('Welcome back'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 26,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.45,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            tr('Sign in to continue your career journey.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                          SizedBox(height: compact ? 20 : 26),
                          Container(
                            padding: EdgeInsets.all(compact ? 18 : 22),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: const Color(0xFFE7ECF5),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x120B2E59),
                                  blurRadius: 28,
                                  offset: Offset(0, 12),
                                ),
                              ],
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: _fieldDecoration(
                                      label: tr('Email Address'),
                                      icon: Icons.alternate_email_rounded,
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          !value.contains('@')) {
                                        return tr(
                                          'Please enter a valid email address',
                                        );
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) {
                                      if (!state.isBusy) _submit();
                                    },
                                    decoration:
                                        _fieldDecoration(
                                          label: tr('Password'),
                                          icon: Icons.lock_outline_rounded,
                                        ).copyWith(
                                          suffixIcon: IconButton(
                                            tooltip: tr(
                                              _obscurePassword
                                                  ? 'Show password'
                                                  : 'Hide password',
                                            ),
                                            onPressed: () => setState(
                                              () => _obscurePassword =
                                                  !_obscurePassword,
                                            ),
                                            icon: Icon(
                                              _obscurePassword
                                                  ? Icons.visibility_outlined
                                                  : Icons
                                                        .visibility_off_outlined,
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                    validator: (value) {
                                      if (value == null || value.length < 6) {
                                        return tr(
                                          'Password must be at least 6 characters',
                                        );
                                      }
                                      return null;
                                    },
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: state.isBusy
                                          ? null
                                          : _forgotPassword,
                                      child: Text(tr('Forgot Password?')),
                                    ),
                                  ),
                                  SizedBox(
                                    height: 52,
                                    child: FilledButton(
                                      onPressed: state.isBusy
                                          ? null
                                          : () => _submit(),
                                      style: FilledButton.styleFrom(
                                        elevation: 2,
                                        shadowColor: AppTheme.primary
                                            .withValues(alpha: 0.24),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      child: state.isBusy
                                          ? const SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(tr('Sign In')),
                                                const SizedBox(width: 8),
                                                const Icon(
                                                  Icons.arrow_forward_rounded,
                                                  size: 18,
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 10 : 14),
                          if (!state.isGuest)
                            TextButton(
                              onPressed: state.isBusy
                                  ? null
                                  : state.browseAsGuest,
                              child: Text(tr('Browse as guest')),
                            ),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                tr("Don't have an account?"),
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => const RegisterScreen(),
                                    ),
                                  );
                                  if (context.mounted &&
                                      state.isAuthenticated &&
                                      Navigator.canPop(context)) {
                                    Navigator.pop(context);
                                  }
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: const Size(0, 40),
                                ),
                                child: Text(
                                  tr('Create Account'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5EAF2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }
}

class _SoftOrb extends StatelessWidget {
  const _SoftOrb({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 270,
        height: 270,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
