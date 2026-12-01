import 'package:flutter/material.dart';
import 'tokens.dart';

ThemeData buildTheme(NzColors c) {
  final brightness = c.isDark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: c.accent,
    brightness: brightness,
  ).copyWith(
    primary: c.accent,
    onPrimary: const Color(0xFF1A1206),
    secondary: c.accentDeep,
    surface: c.panel,
    onSurface: c.text,
    error: c.danger,
    outline: c.border,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Outfit',
    scaffoldBackgroundColor: c.canvas,
    canvasColor: c.canvas,
    splashFactory: InkSparkle.splashFactory,
    extensions: [c],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text, fontFamily: 'Outfit'),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: c.textMuted, size: 18),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r1), border: Border.all(color: c.border)),
      textStyle: NzText.small.copyWith(color: c.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.panelAlt,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: NzText.body.copyWith(color: c.textFaint),
      labelStyle: NzText.small.copyWith(color: c.textMuted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Nz.r2), borderSide: BorderSide(color: c.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Nz.r2), borderSide: BorderSide(color: c.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Nz.r2), borderSide: BorderSide(color: c.accent, width: 1.4)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.panel,
      modalBackgroundColor: c.panel,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Nz.r4))),
      showDragHandle: true,
      dragHandleColor: c.textFaint,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.panel,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Nz.r4), side: BorderSide(color: c.border)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.pillDone,
      contentTextStyle: NzText.bodyStrong.copyWith(color: c.pillDoneText),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Nz.r2)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? const Color(0xFF1A1206) : c.textMuted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accent : c.pillIdle),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accent : Colors.transparent),
      checkColor: WidgetStateProperty.all(const Color(0xFF1A1206)),
      side: BorderSide(color: c.textFaint, width: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
    }),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(c.textFaint.withValues(alpha: 0.4)),
      radius: const Radius.circular(8),
      thickness: WidgetStateProperty.all(5),
    ),
  );
}
