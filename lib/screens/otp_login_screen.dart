// This file is intentionally left as a stub.
// Phone OTP login has been removed from this app.
// All authentication is handled via email/password + Forgot Password OTP flow.
// This file exists only to prevent any lingering import errors during migration.
// You can safely DELETE this file from lib/screens/.

import 'package:flutter/material.dart';
import 'login_screen.dart';

/// @deprecated — Phone OTP login removed. Redirects to LoginScreen.
class OtpLoginScreen extends StatelessWidget {
  const OtpLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Immediately redirect to the login screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    });

    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}