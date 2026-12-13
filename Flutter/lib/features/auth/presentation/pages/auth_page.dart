import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/segmented_tabs.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_header.dart';
import '../widgets/disclaimer_footer.dart';
import '../widgets/sign_in_form.dart';
import '../widgets/sign_up_form.dart';

class AuthPage extends ConsumerStatefulWidget {
  final int initialTab;
  const AuthPage({super.key, this.initialTab = 0});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  late int _tab = widget.initialTab;
  bool get _isSignIn => _tab == 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final notice = ref.watch(authNoticeProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            children: [
              const AuthHeader(),
              if (notice != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.isDark ? const Color(0x26FDF1CC) : const Color(0xFFEEE2BE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: c.textPrimary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(notice,
                            style: AppText.body(12, c.textPrimary, w: FontWeight.w500, ls: 0.24, h: 18 / 12)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SegmentedTabs(
                tabs: const ['Sign In', 'Sign Up'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_isSignIn ? 'Welcome back' : 'Create your account',
                          style: AppText.heading(20, c.textPrimary, ls: -0.2, h: 28 / 20)),
                      const SizedBox(height: 4),
                      Text(
                        _isSignIn
                            ? 'Take a breath. Check in with your energy and pace.'
                            : 'A calm space to understand your energy and pace.',
                        style: AppText.body(14, c.textSecondary, h: 20 / 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AppCard(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _isSignIn
                      ? const SignInForm(key: ValueKey('in'))
                      : const SignUpForm(key: ValueKey('up')),
                ),
              ),
              const SizedBox(height: 24),
              const DisclaimerFooter(),
            ],
          ),
        ),
      ),
    );
  }
}