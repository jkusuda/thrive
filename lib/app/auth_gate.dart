import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_provider.dart';
import '../screens/login_screen.dart';
import '../screens/onboarding_screen.dart';
import '../theme/palette.dart';
import 'home_shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isLoading) {
      return const Scaffold(
        backgroundColor: Palette.cream,
        body: Center(
          child: CircularProgressIndicator(color: Palette.moss),
        ),
      );
    }

    // Signed in — go straight to app
    if (auth.user != null) {
      return const Scaffold(
        backgroundColor: Palette.cream,
        body: HomeShell(),
      );
    }

    // Previously signed in but session expired — ask to sign back in
    if (auth.hasSignedIn) {
      return const LoginScreen();
    }

    // Brand new user — show onboarding
    return const OnboardingScreen();
  }
}
