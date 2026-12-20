import 'dart:ui';
import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/cinematic_background.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.authService});
  final AuthService authService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_refresh);
    _passwordController.addListener(_refresh);
    _confirmPasswordController.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String get _password => _passwordController.text;
  String get _confirm => _confirmPasswordController.text;
  bool get _hasMinLength => _password.length >= 6;
  bool get _hasUppercase => RegExp(r'[A-Z]').hasMatch(_password);
  bool get _hasLowercase => RegExp(r'[a-z]').hasMatch(_password);
  bool get _hasDigit => RegExp(r'\d').hasMatch(_password);
  bool get _passwordsMatch => _confirm.isNotEmpty && _password == _confirm;
  bool get _isPasswordValid => _hasMinLength && _hasUppercase && _hasLowercase && _hasDigit;
  bool get _canSubmit => !_loading && _emailController.text.trim().contains('@') && _isPasswordValid && _passwordsMatch;

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (!_isPasswordValid) { setState(() => _error = 'Please meet all password requirements.'); return; }
    if (!_passwordsMatch) { setState(() => _error = 'Passwords do not match.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      await widget.authService.register(_emailController.text.trim(), _passwordController.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account created successfully.')));
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not create account.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: CinematicBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(color: const Color(0xDD14141D), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white.withOpacity(0.08))),
                      child: Form(
                        key: _formKey,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Align(alignment: Alignment.centerLeft, child: IconButton.filledTonal(onPressed: _loading ? null : () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back_rounded))),
                          const SizedBox(height: 8),
                          Align(alignment: Alignment.centerLeft, child: Text('Create account', style: theme.textTheme.headlineSmall)),
                          const SizedBox(height: 8),
                          Align(alignment: Alignment.centerLeft, child: Text('Register to access the FilmMosaic catalog.', style: theme.textTheme.bodySmall)),
                          const SizedBox(height: 24),
                          TextFormField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)), validator: (v) { final x = v?.trim() ?? ''; if (x.isEmpty) return 'Email is required.'; if (!x.contains('@')) return 'Enter a valid email.'; return null; }),
                          const SizedBox(height: 16),
                          TextFormField(controller: _passwordController, obscureText: _obscurePassword, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline_rounded), suffixIcon: IconButton(onPressed: () => setState(() => _obscurePassword = !_obscurePassword), icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined))), validator: (v) { if (v == null || v.isEmpty) return 'Password is required.'; if (!_isPasswordValid) return 'Password does not meet requirements.'; return null; }),
                          const SizedBox(height: 16),
                          _PasswordRequirementsCard(hasMinLength: _hasMinLength, hasUppercase: _hasUppercase, hasLowercase: _hasLowercase, hasDigit: _hasDigit),
                          const SizedBox(height: 16),
                          TextFormField(controller: _confirmPasswordController, obscureText: _obscureConfirm, onFieldSubmitted: (_) => _register(), decoration: InputDecoration(labelText: 'Confirm password', prefixIcon: const Icon(Icons.lock_reset_outlined), suffixIcon: IconButton(onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm), icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined))), validator: (v) { if (v == null || v.isEmpty) return 'Please confirm your password.'; if (v != _passwordController.text) return 'Passwords do not match.'; return null; }),
                          if (_confirmPasswordController.text.isNotEmpty) ...[const SizedBox(height: 12), _RequirementRow(label: 'Passwords match', met: _passwordsMatch)],
                          if (_error != null) ...[const SizedBox(height: 16), _ErrorBox(message: _error!)],
                          const SizedBox(height: 24),
                          FilledButton(onPressed: _canSubmit ? _register : null, child: _loading ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Create account')),
                          const SizedBox(height: 10),
                          TextButton(onPressed: _loading ? null : () => Navigator.of(context).pop(), child: const Text('Already have an account? Sign in')),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordRequirementsCard extends StatelessWidget {
  const _PasswordRequirementsCard({required this.hasMinLength, required this.hasUppercase, required this.hasLowercase, required this.hasDigit});
  final bool hasMinLength, hasUppercase, hasLowercase, hasDigit;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF1A1A24), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Password requirements', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 12),
        _RequirementRow(label: 'At least 6 characters', met: hasMinLength),
        _RequirementRow(label: 'At least 1 uppercase letter', met: hasUppercase),
        _RequirementRow(label: 'At least 1 lowercase letter', met: hasLowercase),
        _RequirementRow(label: 'At least 1 number', met: hasDigit),
      ]),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.label, required this.met});
  final String label;
  final bool met;
  @override
  Widget build(BuildContext context) {
    final color = met ? const Color(0xFF2ECC71) : const Color(0xFFFF5D73);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [Icon(met ? Icons.check_circle : Icons.cancel, color: color, size: 18), const SizedBox(width: 10), Expanded(child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)))]),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(width: double.infinity, padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0x33FF5D73), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x55FF5D73))), child: Text(message, style: const TextStyle(color: Color(0xFFFFB3BF), fontWeight: FontWeight.w700)));
  }
}
