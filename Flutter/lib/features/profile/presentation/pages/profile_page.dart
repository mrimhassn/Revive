import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/appearance_section.dart';
import '../widgets/edit_profile_card.dart';
import '../widgets/profile_hero.dart';
import '../widgets/settings_kit.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final async = ref.watch(profileProvider);

    return Scaffold(
      appBar: const AppTopBar(title: 'Profile'),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(profileProvider)),
        data: (p) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileHero(p: p),
              const SizedBox(height: 12),
              if (_editing)
                EditProfileCard(profile: p, onDone: () => setState(() => _editing = false))
              else
                GestureDetector(
                  onTap: () => setState(() => _editing = true),
                  child: Container(
                    height: 44,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: c.surfaceVariant,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(color: context.hairline),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_outlined, size: 16, color: context.ink),
                        const SizedBox(width: 6),
                        Text('Edit profile',
                            style: AppText.body(14, context.ink, w: FontWeight.w600, ls: 0.14)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const AppearanceSection(),
              const SizedBox(height: 24),
              const SectionHeader(icon: Icons.info_outline, title: 'About'),
              const SizedBox(height: 8),
              SettingsCard(
                child: Text(
                  'ReVive is a burnout screening and support tool. It is not a medical diagnosis and does not replace a qualified professional.',
                  style: AppText.body(13, c.textSecondary, h: 20 / 13),
                ),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => ref.read(authProvider.notifier).logout(),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(color: context.inkFill, borderRadius: BorderRadius.circular(9999)),
                  alignment: Alignment.center,
                  child: Text('Log out',
                      style: AppText.body(14, context.onInkFill, w: FontWeight.w600, ls: 0.14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}