import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/screens/login_screen.dart';
import 'package:anycook/screens/onboarding_screen.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    String? error;
    if (username.isEmpty || email.isEmpty || password.isEmpty || _confirmPasswordController.text.isEmpty) {
      error = 'Fill in all four boxes.';
    } else if (password != _confirmPasswordController.text) {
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
    final appState = context.read<AppState>();
    final wasGuestWithStuff = !appState.isLoggedIn &&
        (appState.appliances.isNotEmpty || appState.pantryIngredients.isNotEmpty || appState.userRecipes.isNotEmpty);
    // Backend needed: create the account on a server and verify the email.
    final result = await appState.signup(username, password, email);
    if (!mounted) return;
    if (result != null) {
      setState(() {
        _busy = false;
        _error = result;
      });
      return;
    }
    if (wasGuestWithStuff) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome! Your kitchen and pantry moved into your new account.')),
      );
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => homeAfterSignIn(appState)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    watchDarkMode(context);
    return AuthLayout(
      title: 'Create your account',
      subtitle: 'Start as a Taste Tester. Share recipes to climb the ranks.',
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
          label: 'Email',
          controller: _emailController,
          hint: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        AuthField(
          label: 'Password',
          controller: _passwordController,
          hint: 'At least 6 characters',
          obscure: _obscurePassword,
          textInputAction: TextInputAction.next,
          suffix: IconButton(
            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
            icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppColors.muted, size: 20),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        AuthField(
          label: 'Confirm password',
          controller: _confirmPasswordController,
          hint: 'Type it again',
          obscure: _obscurePassword,
          onSubmitted: (_) => _handleSignup(),
        ),
        Text(
          'Your account lives on this device for now. Your password is never stored, only a scrambled fingerprint of it.',
          style: TextStyle(fontSize: 12, height: 1.45, color: AppColors.muted),
        ),
        FilledButton(
          onPressed: _busy ? null : _handleSignup,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: _busy
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.onAccent),
                )
              : const Text('Create account'),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Already have an account?', style: TextStyle(color: AppColors.muted, fontSize: 14)),
            TextButton(onPressed: () => Navigator.maybePop(context), child: const Text('Sign in')),
          ],
        ),
      ],
    );
  }
}
