import 'package:flutter/material.dart';
import 'package:anycook/screens/login_screen.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';

/// Three steps: who are you → enter the code → choose a new password.
/// (Local mock: there's no email server yet, any 6-digit code works.)
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  int _currentStep = 0;
  bool _obscure = true;
  final _identityController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _identityController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  void _nextStep() {
    FocusScope.of(context).unfocus();
    if (_currentStep == 0) {
      if (_identityController.text.trim().isEmpty) return _toast('Enter your username or email');
      // Backend needed: send password reset email
      setState(() => _currentStep = 1);
    } else if (_currentStep == 1) {
      if (_codeController.text.trim().length != 6) return _toast('Enter the 6-digit code');
      // Backend needed: verify reset code
      setState(() => _currentStep = 2);
    } else {
      final pass = _newPasswordController.text;
      if (pass.length < 6) return _toast('Use at least 6 characters');
      if (pass != _confirmPasswordController.text) return _toast("Those passwords don't match");
      // Backend needed: update password on server
      _toast('Password reset. Sign in with your new password.');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    watchDarkMode(context);

    final titles = ['Reset your password', 'Check your inbox', 'Choose a new password'];
    final subtitles = [
      "Enter your username or email and we'll send you a 6-digit code.",
      'We sent a code to ${_identityController.text.trim().isEmpty ? 'you' : _identityController.text.trim()}.',
      'Make it at least 6 characters.',
    ];

    final List<Widget> fields = switch (_currentStep) {
      0 => [
          AuthField(
            label: 'Username or email',
            controller: _identityController,
            hint: 'moonmaiden',
            onSubmitted: (_) => _nextStep(),
          ),
        ],
      1 => [
          AuthField(
            label: '6-digit code',
            controller: _codeController,
            hint: '123456',
            keyboardType: TextInputType.number,
            onSubmitted: (_) => _nextStep(),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _toast('A new code is on its way'),
              child: const Text("Didn't get it? Send again"),
            ),
          ),
        ],
      _ => [
          AuthField(
            label: 'New password',
            controller: _newPasswordController,
            hint: 'At least 6 characters',
            obscure: _obscure,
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
            onSubmitted: (_) => _nextStep(),
          ),
        ],
    };

    return AuthLayout(
      title: titles[_currentStep],
      subtitle: subtitles[_currentStep],
      showBack: true,
      children: [
        // Step dots
        Row(
          children: [
            for (var i = 0; i < 3; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(right: 6),
                width: i == _currentStep ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i <= _currentStep ? AppColors.accent : AppColors.lineStrong,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
        ...fields,
        FilledButton(
          onPressed: _nextStep,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(['Send code', 'Check code', 'Reset password'][_currentStep]),
        ),
        if (_currentStep > 0)
          TextButton(
            onPressed: () => setState(() => _currentStep -= 1),
            child: const Text('Back a step'),
          ),
      ],
    );
  }
}
