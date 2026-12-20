import 'dart:ui';
import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/cinematic_background.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authService});
  final AuthService authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await widget.authService.login(_emailController.text.trim(), _passwordController.text);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not connect to FilmMosaic.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openRegister() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => RegisterScreen(authService: widget.authService)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: CinematicBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 950;
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1150),
                    child: wide
                        ? Row(children: [
                            Expanded(child: _Hero(theme: theme)),
                            const SizedBox(width: 56),
                            SizedBox(width: 440, child: _Card(formKey: _formKey, email: _emailController, password: _passwordController, obscure: _obscure, loading: _loading, error: _error, onToggle: () => setState(() => _obscure = !_obscure), onLogin: _login, onRegister: _openRegister)),
                          ])
                        : Column(children: [
                            _Hero(theme: theme, compact: true),
                            const SizedBox(height: 28),
                            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: _Card(formKey: _formKey, email: _emailController, password: _passwordController, obscure: _obscure, loading: _loading, error: _error, onToggle: () => setState(() => _obscure = !_obscure), onLogin: _login, onRegister: _openRegister)),
                          ]),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.theme, this.compact = false});
  final ThemeData theme;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            Container(width: 58, height: 58, decoration: BoxDecoration(color: const Color(0xFFE50914), borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.movie_filter_rounded, color: Colors.white, size: 34)),
            const SizedBox(width: 14),
            Text('FilmMosaic', style: theme.textTheme.headlineMedium?.copyWith(fontSize: compact ? 34 : 44)),
          ],
        ),
        const SizedBox(height: 22),
        Text('Cinema, organized beautifully.', textAlign: compact ? TextAlign.center : TextAlign.left, style: theme.textTheme.headlineLarge?.copyWith(fontSize: compact ? 38 : 64, height: 0.98)),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Text('Search movies, build a catalog, and explore a streaming-style platform with a polished web and mobile experience.', textAlign: compact ? TextAlign.center : TextAlign.left, style: theme.textTheme.titleMedium?.copyWith(color: Colors.white.withOpacity(0.76), fontWeight: FontWeight.w500, height: 1.45)),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.formKey, required this.email, required this.password, required this.obscure, required this.loading, required this.error, required this.onToggle, required this.onLogin, required this.onRegister});
  final GlobalKey<FormState> formKey;
  final TextEditingController email;
  final TextEditingController password;
  final bool obscure;
  final bool loading;
  final String? error;
  final VoidCallback onToggle;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(color: const Color(0xDD14141D), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white.withOpacity(0.08))),
          child: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Align(alignment: Alignment.centerLeft, child: Text('Sign in', style: theme.textTheme.headlineSmall)),
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: Text('Access your account to continue.', style: theme.textTheme.bodySmall)),
              const SizedBox(height: 26),
              TextFormField(controller: email, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)), validator: (v) { final x = v?.trim() ?? ''; if (x.isEmpty) return 'Email is required.'; if (!x.contains('@')) return 'Enter a valid email.'; return null; }),
              const SizedBox(height: 16),
              TextFormField(controller: password, obscureText: obscure, onFieldSubmitted: (_) => onLogin(), decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline_rounded), suffixIcon: IconButton(onPressed: onToggle, icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined))), validator: (v) => v == null || v.isEmpty ? 'Password is required.' : null),
              if (error != null) ...[const SizedBox(height: 16), _ErrorBox(message: error!)],
              const SizedBox(height: 24),
              FilledButton(onPressed: loading ? null : onLogin, child: loading ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Sign in')),
              const SizedBox(height: 10),
              TextButton(onPressed: loading ? null : onRegister, child: const Text('Create a new account')),
              const SizedBox(height: 10),
            ]),
          ),
        ),
      ),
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
