import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/screens/login_screen.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  void _handleChangePassword() {
    final oldPassword = _oldPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (oldPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      return _toast('Fill in all three boxes');
    }
    if (newPassword.length < 6) return _toast('Use at least 6 characters for the new password');
    if (newPassword != confirmPassword) return _toast("The new passwords don't match");

    // Backend needed: update password on server
    final success = context.read<AppState>().changePassword(oldPassword, newPassword);
    if (!success) return _toast('Your current password is incorrect');
    _toast('Password changed');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    watchDarkMode(context);

    Widget eye() => IconButton(
          tooltip: _obscure ? 'Show passwords' : 'Hide passwords',
          icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: AppColors.muted, size: 20),
          onPressed: () => setState(() => _obscure = !_obscure),
        );

    return AuthLayout(
      title: 'Change password',
      subtitle: 'Enter your current password, then pick a new one.',
      showBack: true,
      children: [
        AuthField(
          label: 'Current password',
          controller: _oldPasswordController,
          obscure: _obscure,
          suffix: eye(),
          textInputAction: TextInputAction.next,
        ),
        AuthField(
          label: 'New password',
          controller: _newPasswordController,
          hint: 'At least 6 characters',
          obscure: _obscure,
          textInputAction: TextInputAction.next,
        ),
        AuthField(
          label: 'Confirm new password',
          controller: _confirmPasswordController,
          hint: 'Type it again',
          obscure: _obscure,
          onSubmitted: (_) => _handleChangePassword(),
        ),
        FilledButton(
          onPressed: _handleChangePassword,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: const Text('Change password'),
        ),
        TextButton(
          onPressed: () => Navigator.maybePop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
