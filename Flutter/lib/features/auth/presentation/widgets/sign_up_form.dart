import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/device_time_zone.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../../core/widgets/segmented_choice.dart';
import '../../domain/entities/auth_session.dart';
import '../providers/auth_provider.dart';

class SignUpForm extends ConsumerStatefulWidget {
  const SignUpForm({super.key});

  @override
  ConsumerState<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends ConsumerState<SignUpForm> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _age = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  bool _obscure = true;
  bool _obscure2 = true;
  bool _agree = false;
  bool _loading = false;
  int _genderIdx = 2;
  int _yearIdx = 0;
  String? _error;
  Map<String, String> _errs = {};

  static const _genders = ['male', 'female', 'prefer_not_to_say'];
  static const _genderLabels = ['Male', 'Female', 'Prefer not'];

  @override
  void dispose() {
    for (final c in [_name, _email, _age, _pass, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _validate() {
    final e = <String, String>{};
    void add(String k, String? v) {
      if (v != null) e[k] = v;
    }

    add('name', validateFullName(_name.text));
    add('email', validateEmail(_email.text));
    add('age', validateAge(_age.text));
    add('pass', validatePassword(_pass.text));
    if (_confirm.text != _pass.text) e['confirm'] = 'Passwords do not match';
    return e;
  }
  Future<void> _submit() async {
    final errs = _validate();
    setState(() {
      _errs = errs;
      _error = null;
    });
    if (errs.isNotEmpty) return;
    if (!_agree) {
      setState(() => _error = 'Please confirm that ReVive is a screening tool, not a diagnosis.');
      return;
    }

    setState(() => _loading = true);
    try {
      final tz = await deviceTimeZone();
      await ref.read(authProvider.notifier).register(RegisterInput(
        fullName: _name.text.trim(),
        email: _email.text.trim().toLowerCase(),
        password: _pass.text,
        age: int.parse(_age.text.trim()),
        gender: _genders[_genderIdx],
        academicYear: _yearIdx + 1,
        timeZone: tz,
      ));
      // Navigation is handled by the router redirect.
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fullMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(t, style: AppText.body(12, context.colors.textSecondary, w: FontWeight.w500, ls: 0.24)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        AppTextField(
          controller: _name,
          label: 'Full Name',
          hint: 'Your full name',
          prefixIcon: Icons.person_outline,
          maxLength: 100,
          errorText: _errs['name'],
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _email,
          label: 'Student Email',
          hint: 'you@university.edu',
          prefixIcon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          errorText: _errs['email'],
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _age,
          label: 'Age',
          hint: '18 – 60',
          prefixIcon: Icons.cake_outlined,
          keyboardType: TextInputType.number,
          maxLength: 2,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          errorText: _errs['age'],
        ),
        const SizedBox(height: 16),
        _label('Gender'),
        SegmentedChoice(
          labels: _genderLabels,
          selected: _genderIdx,
          onChanged: (i) => setState(() => _genderIdx = i),
        ),
        const SizedBox(height: 16),
        _label('Academic Year'),
        SegmentedChoice(
          large: true,
          labels: const ['1', '2', '3', '4'],
          selected: _yearIdx,
          onChanged: (i) => setState(() => _yearIdx = i),
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _pass,
          label: 'Password',
          hint: 'Create a password',
          prefixIcon: Icons.lock_outline,
          obscure: _obscure,
          maxLength: 64,
          onToggleObscure: () => setState(() => _obscure = !_obscure),
          errorText: _errs['pass'],
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _confirm,
          label: 'Confirm Password',
          hint: 'Re-enter your password',
          prefixIcon: Icons.lock_outline,
          obscure: _obscure2,
          maxLength: 64,
          onToggleObscure: () => setState(() => _obscure2 = !_obscure2),
          errorText: _errs['confirm'],
        ),
        const SizedBox(height: 16),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _agree = !_agree),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 20,
                height: 20,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: _agree ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _agree ? c.primary : c.hint, width: 1.5),
                ),
                child: _agree ? Icon(Icons.check, size: 14, color: c.onPrimary) : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'I understand ReVive is a screening tool, not a medical diagnosis.',
                  style: AppText.body(12, c.textSecondary, h: 18 / 12),
                ),
              ),
            ],
          ),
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
          label: _loading ? 'Creating account…' : 'Create Account',
          trailingIcon: _loading ? null : Icons.arrow_forward,
          onPressed: _loading ? null : _submit,
        ),
      ],
    );
  }
}