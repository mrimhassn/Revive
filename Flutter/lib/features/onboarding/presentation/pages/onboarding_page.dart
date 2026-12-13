import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../widgets/feature_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/storage/app_prefs.dart';

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final titleColor = isDark ? const Color(0xFFFDF1CC) : const Color(0xFF0F1743);
    final subtitleColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF46464F);
    final ctaBg = isDark ? const Color(0xFFFDF1CC) : const Color(0xFF0F1743);
    final ctaFg = isDark ? const Color(0xFF010736) : const Color(0xFFEEE2BE);
    final glow = isDark ? const Color(0x33FDF1CC) : const Color(0x99EEE2BE);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 32),
          child: Column(
            children: [
              const SizedBox(height: 24),
              // Logo + glow
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: -24,
                      top: -24,
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(color: glow, shape: BoxShape.circle),
                        ),
                      ),
                    ),
                    Container(
                      width: 112,
                      height: 112,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: c.surface,
                        shape: BoxShape.circle,
                        border: isDark ? Border.all(color: c.border) : null,
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x1A000000),
                              offset: Offset(0, 4),
                              blurRadius: 6,
                              spreadRadius: -1),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          AppAssets.logo,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: glow,
                            child: Icon(Icons.monitor_heart_outlined, color: titleColor, size: 40),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('ReVive',
                  style: GoogleFontsBold.heading(28, titleColor)),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 270),
                child: Text(
                  'Early Burnout Detection & Guided Recovery',
                  textAlign: TextAlign.center,
                  style: AppText.body(16, subtitleColor, h: 24 / 16),
                ),
              ),
              const SizedBox(height: 32),
              FeatureTile(
                icon: Icons.monitor_heart_outlined,
                iconBg: isDark ? const Color(0x26FDF1CC) : const Color(0xFFEEE2BE),
                title: 'Gentle Burnout Radar',
                subtitle: 'Spot early fatigue before it overwhelms you',
              ),
              const SizedBox(height: 8),
              FeatureTile(
                icon: Icons.self_improvement,
                iconBg: isDark ? const Color(0x99203A72) : const Color(0xFFDAE2FF),
                title: 'Stage-Specific Care',
                subtitle: 'Tailored 3-minute resets for your energy level',
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ctaBg,
                    foregroundColor: ctaFg,
                    elevation: 4,
                    shadowColor: const Color(0x33000000),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    ref.read(appPrefsProvider).setOnboardingSeen();
                    context.go(Routes.auth);
                  },                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Get Started',
                          style: AppText.body(14, ctaFg, w: FontWeight.w600, ls: 0.14)),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_forward, size: 14, color: ctaFg),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  ref.read(appPrefsProvider).setOnboardingSeen();
                  context.go(Routes.auth);
                },                child: Text('I already have an account',
                    style: AppText.body(12, subtitleColor, w: FontWeight.w500, ls: 0.24)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Plus Jakarta Sans Bold (28) — used only for the hero title.
class GoogleFontsBold {
  static TextStyle heading(double size, Color color) =>
      AppText.heading(size, color, ls: -0.7, h: 36 / 28)
          .copyWith(fontWeight: FontWeight.w700);
}