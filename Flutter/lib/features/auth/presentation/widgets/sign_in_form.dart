import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../providers/auth_provider.dart';

class SignInForm extends ConsumerStatefulWidget {
  const SignInForm({super.key});

  @override
  ConsumerState<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends ConsumerState<SignInForm> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;
  String? _emailErr;
  String? _passErr;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final emailErr = validateEmail(email);
    setState(() {
      _emailErr = emailErr;
      _passErr = _pass.text.isEmpty ? 'Enter your password' : null;
      _error = null;
    });
    if (emailErr != null || _pass.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).login(email, _pass.text);
      // Navigation is handled by the router redirect.
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fullMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        AppTextField(
          controller: _email,
          label: 'Student Email',
          hint: 'you@university.edu',
          prefixIcon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          errorText: _emailErr,
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _pass,
          label: 'Password',
          hint: 'Enter your password',
          prefixIcon: Icons.lock_outline,
          obscure: _obscure,
          onToggleObscure: () => setState(() => _obscure = !_obscure),
          errorText: _passErr,
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(_error!, style: AppText.body(12, c.danger, h: 18 / 12)),
          ),
        ],
        const SizedBox(height: 20),
        PrimaryPillButton(
          label: _loading ? 'Signing in…' : 'Sign In',
          trailingIcon: _loading ? null : Icons.arrow_forward,
          onPressed: _loading ? null : _submit,
        ),
      ],
    );
  }
}