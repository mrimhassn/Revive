import 'package:flutter/material.dart';
import 'app_colors.dart';

class RiskPalette {
  final Color risk, riskStrip, riskStripFg, ok, track, zone, fillTint, neutralStrip, inset;
  const RiskPalette({
    required this.risk,
    required this.riskStrip,
    required this.riskStripFg,
    required this.ok,
    required this.track,
    required this.zone,
    required this.fillTint,
    required this.neutralStrip,
    required this.inset,
  });

  static RiskPalette of(BuildContext context) {
    final c = context.colors;
    if (context.isDark) {
      return RiskPalette(
        risk: const Color(0xFFFF8A8A),
        riskStrip: const Color(0x26FF8A8A),
        riskStripFg: const Color(0xFFFF8A8A),
        ok: const Color(0xFFB8C7E8),
        track: c.chipBg,
        zone: const Color(0x4DFDF1CC),
        fillTint: const Color(0x40B8C7E8),
        neutralStrip: c.surfaceVariant,
        inset: c.surfaceVariant,
      );
    }
    return RiskPalette(
      risk: const Color(0xFFBA1A1A),
      riskStrip: const Color(0x99FFDAD6),
      riskStripFg: const Color(0xFF93000A),
      ok: const Color(0xFF455D97),
      track: c.pill,
      zone: const Color(0xB3A5BDFE),
      fillTint: const Color(0x400F1743),
      neutralStrip: c.pill,
      inset: c.surfaceVariant,
    );
  }
}