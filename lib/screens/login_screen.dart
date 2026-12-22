// lib/screens/login_screen.dart
//
// OTP-only Landing -> Email -> OTP Sign In flow for ShopiQ.
//

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/auth/auth_provider.dart';
import 'terms_of_service_page.dart';
import 'shopiq_welcome.dart';
import '../theme/app_theme.dart';

enum _AuthStep { landing, email, otp }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  _AuthStep _step = _AuthStep.landing;
  bool _isSendingOtp = false;

  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()..onTap = _openTerms;
    _privacyRecognizer = TapGestureRecognizer()..onTap = _openPrivacy;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.read<AuthProvider>().isAuthenticated) {
        _navigateToHome();
      }
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _navigateToHome() {
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
  }

  void _showSnack(String msg, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit(color: Colors.white)),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _openTerms() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TermsOfServicePage()));
  }

  void _openPrivacy() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TermsOfServicePage()));
  }

  Future<void> _handleSendOtp() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showSnack('Please enter a valid email address.');
      return;
    }
    setState(() => _isSendingOtp = true);
    try {
      await context.read<AuthProvider>().sendOtp(email: email, purpose: 'SIGNIN');
      if (!mounted) return;
      setState(() => _step = _AuthStep.otp);
      _showSnack('Verification code sent to $email.', isError: false);
    } catch (e) {
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _isSendingOtp = false);
    }
  }

  Future<void> _handleVerifyOtp() async {
    final email = _emailCtrl.text.trim();
    final otp = _otpCtrl.text.trim();
    if (otp.isEmpty) {
      _showSnack('Please enter the verification code.');
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.signInDirect(email: email, otp: otp);
    if (ok) {
      _navigateToHome();
    } else {
      _showSnack(auth.error ?? 'Verification failed. Please check your OTP.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.isLoading || _isSendingOtp;

    return PopScope(
      canPop: _step == _AuthStep.landing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step != _AuthStep.landing) {
          setState(() {
            _step = _step == _AuthStep.otp ? _AuthStep.email : _AuthStep.landing;
          });
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 230),
            switchInCurve: Curves.easeOutCubic,
            child: _step == _AuthStep.landing
                ? ShopiqWelcome(
                    onSignIn: () => setState(() => _step = _AuthStep.email),
                    footer: _buildTermsFooter(),
                  )
                : Center(
                    key: ValueKey(_step),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: CustomScrollView(
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _step == _AuthStep.email
                                ? _buildEmailView(busy)
                                : _buildOtpView(busy),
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

  Widget _buildEmailView(bool busy) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: busy ? null : () => setState(() => _step = _AuthStep.landing),
              icon: const Icon(LucideIcons.arrowLeft, color: AppTheme.primaryText),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Enter your email',
            style: GoogleFonts.outfit(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "We'll send a one-time verification code to sign you in.",
            style: GoogleFonts.outfit(fontSize: 14, color: AppTheme.secondaryText),
          ),
          const SizedBox(height: 28),
          _buildField(
            controller: _emailCtrl,
            label: 'Email Address',
            icon: LucideIcons.mail,
            keyboardType: TextInputType.emailAddress,
            autofocus: true,
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: busy ? null : _handleSendOtp,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: AppTheme.primaryText,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryText),
                  )
                : Text(
                    'Send OTP',
                    style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpView(bool busy) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: busy ? null : () => setState(() => _step = _AuthStep.email),
              icon: const Icon(LucideIcons.arrowLeft, color: AppTheme.primaryText),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Verify OTP',
            style: GoogleFonts.outfit(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Enter the code sent to ${_emailCtrl.text.trim()}',
                  style: GoogleFonts.outfit(fontSize: 14, color: AppTheme.secondaryText),
                ),
              ),
              TextButton(
                onPressed: busy ? null : () => setState(() => _step = _AuthStep.email),
                child: Text(
                  'Change',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildField(
            controller: _otpCtrl,
            label: '6-digit Verification Code',
            icon: LucideIcons.keyRound,
            keyboardType: TextInputType.number,
            autofocus: true,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : _handleSendOtp,
              child: Text(
                'Resend OTP',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryDark,
                ),
              ),
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: busy ? null : _handleVerifyOtp,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: AppTheme.primaryText,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryText),
                  )
                : Text(
                    'Verify & Sign In',
                    style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool autofocus = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      autofocus: autofocus,
      style: GoogleFonts.outfit(fontSize: 15, color: AppTheme.primaryText),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(fontSize: 13, color: AppTheme.secondaryText),
        prefixIcon: Icon(icon, size: 18, color: AppTheme.textTertiary),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryDark, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildTermsFooter() {
    return Text.rich(
      TextSpan(
        style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.secondaryText),
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(
            text: 'Terms of Service',
            style: const TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.w600),
            recognizer: _termsRecognizer,
          ),
          const TextSpan(text: ' and '),
          TextSpan(
            text: 'Privacy Policy',
            style: const TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.w600),
            recognizer: _privacyRecognizer,
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
