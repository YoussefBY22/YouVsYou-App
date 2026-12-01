import 'package:flutter/material.dart';

/// Design tokens. Visual language: near-black canvas, soft graphite panels,
/// amber/orange accent, pill-shaped progress bars, white "active" pills.
/// Every screen reads colors through [NzColors.of(context)] so dark/light
/// themes switch instantly.
class NzColors extends ThemeExtension<NzColors> {
  final Color canvas; // app background
  final Color panel; // main cards
  final Color panelAlt; // nested cards / inputs
  final Color sidebar;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color textFaint;
  final Color accent; // amber
  final Color accentDeep; // orange
  final Color bronze; // "moving" pill
  final Color pillDone; // white pill (dark) / black pill (light)
  final Color pillDoneText;
  final Color pillIdle; // graphite pill
  final Color success;
  final Color danger;
  final Color info;
  final Color activeNav; // selected sidebar item background
  final Color activeNavText;

  const NzColors({
    required this.canvas,
    required this.panel,
    required this.panelAlt,
    required this.sidebar,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.accentDeep,
    required this.bronze,
    required this.pillDone,
    required this.pillDoneText,
    required this.pillIdle,
    required this.success,
    required this.danger,
    required this.info,
    required this.activeNav,
    required this.activeNavText,
  });

  static const dark = NzColors(
    canvas: Color(0xFF0A0A0B),
    panel: Color(0xFF141415),
    panelAlt: Color(0xFF1C1C1E),
    sidebar: Color(0xFF151516),
    border: Color(0xFF242427),
    text: Color(0xFFF4F4F5),
    textMuted: Color(0xFF9A9AA2),
    textFaint: Color(0xFF5C5C63),
    accent: Color(0xFFF7B43C),
    accentDeep: Color(0xFFE8860E),
    bronze: Color(0xFF8C6A35),
    pillDone: Color(0xFFE9E9EA),
    pillDoneText: Color(0xFF111112),
    pillIdle: Color(0xFF26262A),
    success: Color(0xFF4CC38A),
    danger: Color(0xFFEF5B5B),
    info: Color(0xFF6EA8FE),
    activeNav: Color(0xFFF4F4F5),
    activeNavText: Color(0xFF0E0E0F),
  );

  static const light = NzColors(
    canvas: Color(0xFFF2F1EE),
    panel: Color(0xFFFFFFFF),
    panelAlt: Color(0xFFF6F5F2),
    sidebar: Color(0xFFFFFFFF),
    border: Color(0xFFE6E4DF),
    text: Color(0xFF151517),
    textMuted: Color(0xFF6B6B73),
    textFaint: Color(0xFFA9A8AE),
    accent: Color(0xFFF2A92A),
    accentDeep: Color(0xFFE07A06),
    bronze: Color(0xFFC79A55),
    pillDone: Color(0xFF1A1A1C),
    pillDoneText: Color(0xFFFFFFFF),
    pillIdle: Color(0xFFEAE8E3),
    success: Color(0xFF2FA56F),
    danger: Color(0xFFD94848),
    info: Color(0xFF3F7FE0),
    activeNav: Color(0xFF151517),
    activeNavText: Color(0xFFFFFFFF),
  );

  static NzColors of(BuildContext context) =>
      Theme.of(context).extension<NzColors>() ?? dark;

  bool get isDark => canvas.computeLuminance() < 0.2;

  LinearGradient get accentGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent, accentDeep],
      );

  @override
  NzColors copyWith() => this;

  @override
  NzColors lerp(ThemeExtension<NzColors>? other, double t) {
    if (other is! NzColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return NzColors(
      canvas: l(canvas, other.canvas),
      panel: l(panel, other.panel),
      panelAlt: l(panelAlt, other.panelAlt),
      sidebar: l(sidebar, other.sidebar),
      border: l(border, other.border),
      text: l(text, other.text),
      textMuted: l(textMuted, other.textMuted),
      textFaint: l(textFaint, other.textFaint),
      accent: l(accent, other.accent),
      accentDeep: l(accentDeep, other.accentDeep),
      bronze: l(bronze, other.bronze),
      pillDone: l(pillDone, other.pillDone),
      pillDoneText: l(pillDoneText, other.pillDoneText),
      pillIdle: l(pillIdle, other.pillIdle),
      success: l(success, other.success),
      danger: l(danger, other.danger),
      info: l(info, other.info),
      activeNav: l(activeNav, other.activeNav),
      activeNavText: l(activeNavText, other.activeNavText),
    );
  }
}

/// Spacing / radius scale.
class Nz {
  static const double r1 = 8, r2 = 12, r3 = 16, r4 = 20, rPill = 999;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 20, s6 = 24, s8 = 32;
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration med = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 550);
  static const Curve ease = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOutCubic;

  /// TxnCategory palette used by charts (tuned for both themes).
  static const List<Color> palette = [
    Color(0xFFF7B43C),
    Color(0xFFE8860E),
    Color(0xFF8C6A35),
    Color(0xFF6EA8FE),
    Color(0xFF4CC38A),
    Color(0xFFB98CF5),
    Color(0xFFEF5B5B),
    Color(0xFF4FD1C5),
    Color(0xFFF58FB4),
    Color(0xFFA3A3AD),
  ];
}

/// Text styles built on Outfit (variable font → we pass weight both ways).
class NzText {
  static TextStyle _s(double size, FontWeight w, {double? height, double? ls}) => TextStyle(
        fontFamily: 'Outfit',
        fontSize: size,
        fontWeight: w,
        fontVariations: [FontVariation('wght', w.value.toDouble())],
        height: height,
        letterSpacing: ls,
      );

  static TextStyle display = _s(34, FontWeight.w600, height: 1.05, ls: -0.8);
  static TextStyle h1 = _s(26, FontWeight.w600, height: 1.1, ls: -0.5);
  static TextStyle h2 = _s(20, FontWeight.w600, height: 1.15, ls: -0.3);
  static TextStyle h3 = _s(16, FontWeight.w600, height: 1.2, ls: -0.1);
  static TextStyle body = _s(14, FontWeight.w400, height: 1.35);
  static TextStyle bodyStrong = _s(14, FontWeight.w500, height: 1.35);
  static TextStyle small = _s(12.5, FontWeight.w400, height: 1.3);
  static TextStyle smallStrong = _s(12.5, FontWeight.w600, height: 1.3);
  static TextStyle tiny = _s(11, FontWeight.w500, height: 1.2, ls: 0.2);
  static TextStyle overline = _s(10.5, FontWeight.w600, height: 1.2, ls: 1.1);

  /// Big tabular numbers (money, timers).
  static TextStyle number(double size, {FontWeight w = FontWeight.w600}) =>
      _s(size, w, height: 1.0, ls: -0.5).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextStyle mono(double size, {FontWeight w = FontWeight.w500}) => TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: size,
        fontWeight: w,
        fontVariations: [FontVariation('wght', w.value.toDouble())],
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
