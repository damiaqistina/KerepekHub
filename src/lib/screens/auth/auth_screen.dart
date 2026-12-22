import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../owner/authentication.dart';

/// Implements UI-01 customer registration and login flows (FR-01, FR-02)
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.initialIsRegister = false});

  final bool initialIsRegister;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const Color _brandYellow = Color(0xFFF4C430);
  static const Color _linkBlue = Color(0xFF1A73E8);
  static const Color _borderGrey = Color(0xFFDADCE0);
  static const int _minPasswordLength = 6;

  late bool _isRegister;

  final GlobalKey<FormState> _loginFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _registerFormKey = GlobalKey<FormState>();

  final TextEditingController _firstNameCtrl = TextEditingController();
  final TextEditingController _lastNameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmPasswordCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _isRegister = widget.initialIsRegister;
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    final AuthProvider auth = context.read<AuthProvider>();
    final String? role = await auth.login(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    if (role == null) {
      _showSnack(auth.errorMessage ?? 'Login failed.');
      return;
    }

    final bool isOwner = role == 'owner';
    context.read<PaymentProvider>().setOwnerLogin(isOwner);

    final String route = isOwner ? '/owner-home' : '/home';
    Navigator.of(context).pushReplacementNamed(route);
  }

  Future<void> _submitRegister() async {
    if (!_registerFormKey.currentState!.validate()) return;
    final AuthProvider auth = context.read<AuthProvider>();
    final bool ok = await auth.registerCustomer(
      firstName: _firstNameCtrl.text.trim(),
      lastName: _lastNameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    if (!ok) {
      _showSnack(auth.errorMessage ?? 'Registration failed.');
      return;
    }
    _phoneCtrl.clear();
    _passwordCtrl.clear();
    _confirmPasswordCtrl.clear();
    _showSnack(
      'Account created. Please verify your email if prompted, then log in.',
    );
    setState(() => _isRegister = false);
  }

  Future<void> _handleForgotPassword() async {
    final String email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showSnack('Enter your email above first to reset your password.');
      return;
    }
    final AuthProvider auth = context.read<AuthProvider>();
    final bool ok = await auth.resetPassword(email);
    if (!mounted) return;
    _showSnack(
      ok
          ? 'Password reset email sent to $email.'
          : (auth.errorMessage ?? 'Could not send reset email.'),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _fieldDecoration({required String hint, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFB0B5BC), fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _borderGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _brandYellow, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      suffixIcon: suffixIcon,
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF202124),
        ),
      ),
    );
  }

  void _showInfoDialog(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isSubmitting = context.watch<AuthProvider>().isSubmitting;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFECEFF1))),
              ),
              child: Center(
                child: Image.asset(
                  'assets/images/kerepekhub_logo_font.png',
                  height: 28,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Text(
                    'KerepekHub',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 24,
                ),
                child: _isRegister
                    ? _buildRegisterForm(isSubmitting)
                    : _buildLoginForm(isSubmitting),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterForm(bool isSubmitting) {
    return Form(
      key: _registerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 8),
          const Text(
            'Register',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 28),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _fieldLabel('First Name'),
                    TextFormField(
                      controller: _firstNameCtrl,
                      decoration: _fieldDecoration(hint: 'Ahmad'),
                      validator: (String? v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _fieldLabel('Last Name'),
                    TextFormField(
                      controller: _lastNameCtrl,
                      decoration: _fieldDecoration(hint: 'Ali'),
                      validator: (String? v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _fieldLabel('E-mail'),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: _fieldDecoration(hint: 'Enter your email'),
            validator: (String? v) {
              final String value = v?.trim() ?? '';
              if (value.isEmpty) return 'Email is required';
              if (!value.contains('@') || !value.contains('.')) {
                return 'Enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _fieldLabel('Phone Number'),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: _fieldDecoration(hint: '012-3456789'),
            validator: (String? v) {
              final String raw = v?.trim() ?? '';
              if (raw.isEmpty) return 'Phone number is required';
              final String digits = raw.replaceAll(RegExp(r'\D'), '');
              if (digits.length < 9 || digits.length > 13) {
                return 'Enter a valid phone number';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _fieldLabel('Password'),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            decoration: _fieldDecoration(
              hint: '......',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: const Color(0xFF5F6368),
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (String? v) {
              if (v == null || v.length < _minPasswordLength) {
                return 'Password must contain at least $_minPasswordLength characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 4),
          const Text(
            'must contain 6 char.',
            style: TextStyle(fontSize: 11, color: Color(0xFF5F6368)),
          ),
          const SizedBox(height: 14),
          _fieldLabel('Confirm Password'),
          TextFormField(
            controller: _confirmPasswordCtrl,
            obscureText: _obscureConfirm,
            decoration: _fieldDecoration(
              hint: '......',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: const Color(0xFF5F6368),
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (String? v) =>
                v != _passwordCtrl.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 36),
          SizedBox(
            height: 46,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _brandYellow,
                foregroundColor: Colors.black,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onPressed: isSubmitting ? null : _submitRegister,
              child: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create Account'),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            children: <Widget>[
              const Text(
                'By continuing, you agree to our ',
                style: TextStyle(fontSize: 11, color: Color(0xFF5F6368)),
              ),
              GestureDetector(
                onTap: () => _showInfoDialog(
                  'Terms of Service',
                  'KerepekHub customer accounts are used for Serooja snack orders and delivery tracking.',
                ),
                child: const Text(
                  'Terms of Service',
                  style: TextStyle(fontSize: 11, color: _linkBlue),
                ),
              ),
              const Text(
                ' and ',
                style: TextStyle(fontSize: 11, color: Color(0xFF5F6368)),
              ),
              GestureDetector(
                onTap: () => _showInfoDialog(
                  'Privacy Policy',
                  'Personal contact details are protected under PDPA 2010 and are not shared with AI prompts.',
                ),
                child: const Text(
                  'Privacy Policy.',
                  style: TextStyle(fontSize: 11, color: _linkBlue),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: isSubmitting
                ? null
                : () {
                    context.read<AuthProvider>().clearError();
                    setState(() => _isRegister = false);
                  },
            child: const Text('Already have an account? Log in'),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm(bool isSubmitting) {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 24),
          const Text(
            'Login',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 36),
          _fieldLabel('E-mail'),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: _fieldDecoration(hint: 'Enter your email'),
            validator: (String? v) =>
                (v == null || v.trim().isEmpty) ? 'Email is required' : null,
          ),
          const SizedBox(height: 18),
          _fieldLabel('Password'),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            decoration: _fieldDecoration(
              hint: 'Enter your password',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: const Color(0xFF5F6368),
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (String? v) =>
                (v == null || v.isEmpty) ? 'Password is required' : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: isSubmitting ? null : _handleForgotPassword,
              child: const Text(
                'Forgot Password?',
                style: TextStyle(fontSize: 12, color: _linkBlue),
              ),
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            height: 46,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _brandYellow,
                foregroundColor: Colors.black,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onPressed: isSubmitting ? null : _submitLogin,
              child: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Login'),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: isSubmitting
                ? null
                : () {
                    context.read<AuthProvider>().clearError();
                    setState(() => _isRegister = true);
                  },
            child: const Text('New to KerepekHub? Create an account'),
          ),
        ],
      ),
    );
  }
}
