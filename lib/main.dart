import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/screens/onboarding_screen.dart';
import 'package:anycook/screens/login_screen.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/theme/theme_reveal.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the kitchen, pantry, theme etc. saved last time.
  final appState = AppState();
  await appState.load();

  runApp(
    ChangeNotifierProvider.value(
      value: appState,
      // Returning users skip the login screen.
      child: AnyCookApp(startOnDiscovery: appState.hasEntered),
    ),
  );
}

class AnyCookApp extends StatelessWidget {
  final bool startOnDiscovery;
  const AnyCookApp({super.key, this.startOnDiscovery = false});

  @override
  Widget build(BuildContext context) {
    final dark = context.select<AppState, bool>((s) => s.darkMode);
    AppColors.isDark = dark; // every colour getter reads this

    return MaterialApp(
      title: 'AnyCook',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      // The circular reveal is the animation, so the theme itself switches instantly.
      themeAnimationDuration: Duration.zero,
      builder: (context, child) => ThemeReveal(child: child ?? const SizedBox.shrink()),
      home: startOnDiscovery ? homeAfterSignIn(context.read<AppState>()) : LoginScreen(),
    );
  }
}
