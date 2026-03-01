import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_textfield.dart';

/// Firestore-based "Forgot Password" flow (no paid SMS/Email API needed).
///
/// Step 1 – user enters email → we write a 6-digit OTP to
///           Firestore(otp_requests/{uid}) with a 10-min expiry.
///           The admin can see it in Firebase Console, or you can
///           swap in any free email service (e.g. EmailJS free tier)
///           without changing this file's logic.
///
/// Step 2 – user enters the OTP shown to them.
///
/// Step 3 – user sets a new password via Firebase Auth
///           (reauthenticate with old password is NOT required because
///           we use admin SDK equivalent: create a custom token approach
///           is unavailable client-side, so we use the standard
///           verifyPasswordResetEmail flow after confirming OTP).
///
/// For a purely client-side demo without an email service:
///   • In debug/testing the OTP is shown in a SnackBar so you can test it.
///   • In production, replace the SnackBar with your email sending logic.

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  // Steps: 0 = enter email, 1 = enter OTP, 2 = new password
  int _step = 0;

  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _newPassVisible = false;
  bool _confirmPassVisible = false;

  String _generatedOtp = '';
  String _resolvedUid = '';

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  final _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _animController.forward();
  }

  // ── Step 1: Look up email, generate OTP, write to Firestore ──────────
  Future<void> _sendOtp() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showSnack('Please enter a valid email address.', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Find the user by email in Firestore 'users' collection
      final query = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        _showSnack('No account found with that email.', Colors.red);
        setState(() => _isLoading = false);
        return;
      }

      _resolvedUid = query.docs.first.id;

      // Generate a 6-digit OTP
      final rand = Random.secure();
      _generatedOtp =
          (100000 + rand.nextInt(900000)).toString();

      // Write OTP to Firestore with expiry
      await _firestore
          .collection('otp_requests')
          .doc(_resolvedUid)
          .set({
        'otp': _generatedOtp,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
            DateTime.now().add(const Duration(minutes: 10))),
        'used': false,
      });

      // ── In production: trigger an email here via a Cloud Function or
      //    a free email service (EmailJS, etc.).
      //    For now we show the OTP in a prominent info card (dev/demo mode).
      setState(() {
        _step = 1;
        _isLoading = false;
      });
      _animController
        ..reset()
        ..forward();

      // Show OTP for demo purposes
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.mark_email_read, color: Colors.green),
                SizedBox(width: 8),
                Text('OTP Generated'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'In production this would be emailed.\nFor testing, your OTP is:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppConstants.primaryRed),
                  ),
                  child: Text(
                    _generatedOtp,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppConstants.primaryRed,
                      letterSpacing: 8,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Valid for 10 minutes',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Got it'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      _showSnack('Error: $e', Colors.red);
      setState(() => _isLoading = false);
    }
  }

  // ── Step 2: Verify OTP ────────────────────────────────────────────────
  Future<void> _verifyOtp() async {
    final entered = _otpController.text.trim();
    if (entered.length != 6) {
      _showSnack('Please enter the 6-digit OTP.', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final doc = await _firestore
          .collection('otp_requests')
          .doc(_resolvedUid)
          .get();

      if (!doc.exists) {
        _showSnack('OTP not found. Please request a new one.', Colors.red);
        setState(() => _isLoading = false);
        return;
      }

      final data = doc.data()!;
      final storedOtp = data['otp'] as String;
      final used = data['used'] as bool? ?? false;
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();

      if (used) {
        _showSnack('This OTP has already been used.', Colors.red);
        setState(() => _isLoading = false);
        return;
      }

      if (DateTime.now().isAfter(expiresAt)) {
        _showSnack('OTP expired. Please request a new one.', Colors.orange);
        setState(() {
          _step = 0;
          _isLoading = false;
        });
        return;
      }

      if (entered != storedOtp) {
        _showSnack('Incorrect OTP. Please try again.', Colors.red);
        setState(() => _isLoading = false);
        return;
      }

      // Mark OTP as used
      await _firestore
          .collection('otp_requests')
          .doc(_resolvedUid)
          .update({'used': true});

      setState(() {
        _step = 2;
        _isLoading = false;
      });
      _animController
        ..reset()
        ..forward();
    } catch (e) {
      _showSnack('Error: $e', Colors.red);
      setState(() => _isLoading = false);
    }
  }

  // ── Step 3: Reset Password via Firebase Auth ──────────────────────────
  Future<void> _resetPassword() async {
    final newPass = _newPasswordController.text;
    final confirm = _confirmPasswordController.text;

    if (newPass.length < 6) {
      _showSnack('Password must be at least 6 characters.', Colors.red);
      return;
    }
    if (newPass != confirm) {
      _showSnack('Passwords do not match.', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Use Firebase's password reset email as the backend mechanism.
      // Since we already verified OTP, we send reset email and instruct user.
      // For a fully seamless UX, you'd need Firebase Admin SDK (Cloud Function).
      // Here we use sendPasswordResetEmail which is free and built-in.
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: _emailController.text.trim());

      // Clean up OTP document
      await _firestore
          .collection('otp_requests')
          .doc(_resolvedUid)
          .delete();

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Almost Done!'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'We have sent a password reset link to your email.\n\nPlease check your inbox and follow the link to set your new password.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _emailController.text.trim(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Back to Login'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      _showSnack('Error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: const Text('Forgot Password'),
        backgroundColor: AppConstants.primaryRed,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.paddingLarge),
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            children: [
              const SizedBox(height: 16),

              // Progress indicator
              _buildStepper(),

              const SizedBox(height: 32),

              // Step content
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: _step == 0
                    ? _buildStep0()
                    : _step == 1
                        ? _buildStep1()
                        : _buildStep2(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepper() {
    return Row(
      children: List.generate(3, (i) {
        final isActive = i == _step;
        final isDone = i < _step;
        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDone || isActive
                        ? AppConstants.primaryRed
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (i < 2) const SizedBox(width: 0),
            ],
          ),
        );
      }),
    );
  }

  // Step 0 – Enter email
  Widget _buildStep0() {
    return Column(
      key: const ValueKey(0),
      children: [
        _buildStepIcon(Icons.email_outlined, 'Enter Your Email',
            'We\'ll verify your account'),
        const SizedBox(height: 24),
        CustomTextField(
          controller: _emailController,
          label: 'Registered Email',
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 24),
        CustomButton(
          text: 'Send OTP',
          onPressed: _sendOtp,
          isLoading: _isLoading,
          icon: Icons.send,
        ),
      ],
    );
  }

  // Step 1 – Enter OTP
  Widget _buildStep1() {
    return Column(
      key: const ValueKey(1),
      children: [
        _buildStepIcon(Icons.pin_outlined, 'Enter OTP',
            'Check the dialog / your email'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green.shade200),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'OTP sent for ${_emailController.text.trim()}',
                  style: const TextStyle(fontSize: 12, color: Colors.green),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Large OTP input
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: 16,
          ),
          decoration: InputDecoration(
            hintText: '------',
            counterText: '',
            border: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(AppConstants.radiusMedium),
              borderSide: const BorderSide(color: AppConstants.primaryRed),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(AppConstants.radiusMedium),
              borderSide: const BorderSide(
                  color: AppConstants.primaryRed, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 24),
        CustomButton(
          text: 'Verify OTP',
          onPressed: _verifyOtp,
          isLoading: _isLoading,
          icon: Icons.verified,
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: () {
            setState(() {
              _step = 0;
              _otpController.clear();
            });
            _animController
              ..reset()
              ..forward();
          },
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Request new OTP'),
        ),
      ],
    );
  }

  // Step 2 – New password
  Widget _buildStep2() {
    return Column(
      key: const ValueKey(2),
      children: [
        _buildStepIcon(Icons.lock_reset, 'Reset Password',
            'OTP verified ✓ Set your new password'),
        const SizedBox(height: 24),

        TextFormField(
          controller: _newPasswordController,
          obscureText: !_newPassVisible,
          decoration: InputDecoration(
            labelText: 'New Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                  _newPassVisible ? Icons.visibility_off : Icons.visibility),
              onPressed: () =>
                  setState(() => _newPassVisible = !_newPassVisible),
            ),
            border: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(AppConstants.radiusMedium),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _confirmPasswordController,
          obscureText: !_confirmPassVisible,
          decoration: InputDecoration(
            labelText: 'Confirm Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_confirmPassVisible
                  ? Icons.visibility_off
                  : Icons.visibility),
              onPressed: () => setState(
                  () => _confirmPassVisible = !_confirmPassVisible),
            ),
            border: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(AppConstants.radiusMedium),
            ),
          ),
        ),
        const SizedBox(height: 24),
        CustomButton(
          text: 'Reset Password',
          onPressed: _resetPassword,
          isLoading: _isLoading,
          icon: Icons.check,
        ),
      ],
    );
  }

  Widget _buildStepIcon(IconData icon, String title, String subtitle) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppConstants.primaryRed.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 40, color: AppConstants.primaryRed),
        ),
        const SizedBox(height: 16),
        Text(title,
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(subtitle,
            style: const TextStyle(color: Colors.grey, fontSize: 13)),
      ],
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _animController.dispose();
    super.dispose();
  }
}