import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/screens/login_screen.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';

/// Device-only reset: you prove the account is yours with its username and
/// the email used at sign up, then choose a new password.
// Backend needed: a real reset emails a one-time link instead.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    String? error;
    if (_usernameController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _newPasswordController.text.isEmpty) {
      error = 'Fill in your username, email and a new password.';
    } else if (_newPasswordController.text != _confirmPasswordController.text) {
      error = "The two passwords don't match.";
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await context.read<AppState>().resetPassword(
          _usernameController.text,
          _emailController.text,
          _newPasswordController.text,
        );
    if (!mounted) return;
    if (result != null) {
      setState(() {
        _busy = false;
        _error = result;
      });
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password reset. Sign in with your new password.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    watchDarkMode(context);
    return AuthLayout(
      title: 'Reset your password',
      subtitle: 'Enter your username and the email you signed up with, then pick a new password.',
      showBack: true,
      children: [
        if (_error != null) FormError(_error!),
        AuthField(
          label: 'Username',
          controller: _usernameController,
          hint: 'moonmaiden',
          textInputAction: TextInputAction.next,
        ),
        AuthField(
          label: 'Email you signed up with',
          controller: _emailController,
          hint: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        AuthField(
          label: 'New password',
          controller: _newPasswordController,
          hint: 'At least 6 characters',
          obscure: _obscure,
          textInputAction: TextInputAction.next,
          suffix: IconButton(
            tooltip: _obscure ? 'Show password' : 'Hide password',
            icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppColors.muted, size: 20),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
        AuthField(
          label: 'Confirm new password',
          controller: _confirmPasswordController,
          hint: 'Type it again',
          obscure: _obscure,
          onSubmitted: (_) => _reset(),
        ),
        FilledButton(
          onPressed: _busy ? null : _reset,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: _busy
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.onAccent),
                )
              : const Text('Reset password'),
        ),
        Text(
          "Accounts live on this device for now, so there's no reset email yet.",
          style: TextStyle(fontSize: 12, height: 1.45, color: AppColors.muted),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
