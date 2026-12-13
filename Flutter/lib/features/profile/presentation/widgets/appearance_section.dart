import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/theme_provider.dart';
import 'settings_kit.dart';

class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  static const _modes = [ThemeMode.light, ThemeMode.dark, ThemeMode.system];
  static const _labels = ['Light', 'Dark', 'Auto'];
  static const _icons = [Icons.light_mode_outlined, Icons.dark_mode_outlined, Icons.brightness_auto_outlined];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final idx = _modes.indexOf(ref.watch(themeModeProvider));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(icon: Icons.palette_outlined, title: 'Appearance'),
        const SizedBox(height: 8),
        SettingsCard(
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: c.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.isDark ? c.border : const Color(0xCCE3E2DF)),
            ),
            child: Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => ref.read(themeModeProvider.notifier).set(_modes[i]),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: i == idx ? context.inkFill : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Icon(_icons[i], size: 18, color: i == idx ? context.onInkFill : c.textSecondary),
                            const SizedBox(height: 4),
                            Text(_labels[i],
                                style: AppText.body(11, i == idx ? context.onInkFill : c.textSecondary,
                                    w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (i != 2) const SizedBox(width: 4),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}