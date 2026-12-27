import 'package:flutter/material.dart';

/// Sun-Tracking-ST design tokens — single source of truth for the whole app.
class AppColors {
  static const navy = Color(0xFF10243A);
  static const navyDeep = Color(0xFF0B1A2C);
  static const navySoft = Color(0xFF1B3A5C);
  static const primary = Color(0xFFF59E0B);
  static const primaryDark = Color(0xFFD97706);
  static const primarySoft = Color(0xFFFFF3DC);
  static const background = Color(0xFFF4F7FB);
  static const surface = Colors.white;
  static const border = Color(0xFFE3EAF3);
  static const ink = Color(0xFF13263D);
  static const muted = Color(0xFF64748B);
  static const success = Color(0xFF16A34A);
  static const successSoft = Color(0xFFE7F6EC);
  static const danger = Color(0xFFDC2626);
  static const dangerSoft = Color(0xFFFDECEC);
  static const info = Color(0xFF2563EB);
  static const infoSoft = Color(0xFFE8EFFE);
  static const darkBg = Color(0xFF0A1727);
  static const darkSurface = Color(0xFF12253C);
  static const darkBorder = Color(0xFF22395A);
  static const heroGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFF16324F), navy, navyDeep],
  );
  static const orangeGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFFFBBF24), primary, primaryDark],
  );
}

class AppSpace {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0, xl = 32.0;
}

class AppRadius {
  static const sm = 10.0, md = 14.0, lg = 20.0, xl = 28.0;
}

extension AppThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get cardColor => isDark ? AppColors.darkSurface : AppColors.surface;
  Color get borderColor => isDark ? AppColors.darkBorder : AppColors.border;
  Color get mutedColor => isDark ? const Color(0xFF9DB2C8) : AppColors.muted;
  List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: (isDark ? Colors.black : AppColors.navy)
              .withValues(alpha: isDark ? .35 : .06),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];
}

TextTheme _textTheme(Color ink, Color muted) {
  const base = TextTheme();
  TextStyle s(TextStyle? b, double size, FontWeight w, Color c,
          {double h = 1.45}) =>
      (b ?? const TextStyle()).copyWith(
          fontFamily: 'Cairo',
          fontSize: size,
          fontWeight: w,
          color: c,
          height: h);
  return base.copyWith(
    displaySmall: s(base.displaySmall, 36, FontWeight.w800, ink, h: 1.2),
    headlineMedium: s(base.headlineMedium, 28, FontWeight.w800, ink, h: 1.25),
    headlineSmall: s(base.headlineSmall, 23, FontWeight.w800, ink, h: 1.3),
    titleLarge: s(base.titleLarge, 20, FontWeight.w800, ink, h: 1.35),
    titleMedium: s(base.titleMedium, 16, FontWeight.w700, ink),
    titleSmall: s(base.titleSmall, 14, FontWeight.w700, ink),
    bodyLarge: s(base.bodyLarge, 16, FontWeight.w400, ink, h: 1.6),
    bodyMedium: s(base.bodyMedium, 14, FontWeight.w400, ink, h: 1.6),
    bodySmall: s(base.bodySmall, 12.5, FontWeight.w400, muted, h: 1.55),
    labelLarge: s(base.labelLarge, 15, FontWeight.w700, ink),
    labelMedium: s(base.labelMedium, 13, FontWeight.w600, muted),
    labelSmall: s(base.labelSmall, 11.5, FontWeight.w600, muted),
  );
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ink = dark ? const Color(0xFFF1F6FC) : AppColors.ink;
  final muted = dark ? const Color(0xFF9DB2C8) : AppColors.muted;
  final surface = dark ? AppColors.darkSurface : AppColors.surface;
  final border = dark ? AppColors.darkBorder : AppColors.border;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: AppColors.primary,
    onPrimary: AppColors.navy,
    primaryContainer: AppColors.primarySoft,
    onPrimaryContainer: const Color(0xFF7C4A03),
    secondary: AppColors.navySoft,
    onSecondary: Colors.white,
    secondaryContainer: dark ? AppColors.darkBorder : const Color(0xFFE7EEF6),
    onSecondaryContainer: ink,
    tertiary: AppColors.info,
    onTertiary: Colors.white,
    error: AppColors.danger,
    onError: Colors.white,
    errorContainer: AppColors.dangerSoft,
    onErrorContainer: const Color(0xFF8A1F1F),
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: border,
    outlineVariant: border,
    shadow: AppColors.navy,
  );
  final radius = BorderRadius.circular(AppRadius.md);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? AppColors.darkBg : AppColors.background,
    textTheme: _textTheme(ink, muted),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? AppColors.darkBg : AppColors.background,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: ink),
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      hintStyle: TextStyle(fontFamily: 'Cairo', color: muted, fontSize: 14),
      labelStyle: TextStyle(
          fontFamily: 'Cairo',
          color: muted,
          fontSize: 14,
          fontWeight: FontWeight.w600),
      floatingLabelStyle: TextStyle(
          fontFamily: 'Cairo',
          color: AppColors.primaryDark,
          fontSize: 13,
          fontWeight: FontWeight.w700),
      prefixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: radius, borderSide: BorderSide(color: border)),
      enabledBorder: OutlineInputBorder(
          borderRadius: radius, borderSide: BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8)),
      errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.danger)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.danger, width: 1.8)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.navy,
        disabledBackgroundColor: AppColors.primary.withValues(alpha: .45),
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: TextStyle(
            fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        backgroundColor: surface,
        side: BorderSide(color: border),
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: TextStyle(
            fontFamily: 'Cairo', fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryDark,
        textStyle: TextStyle(
            fontFamily: 'Cairo', fontSize: 14.5, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surface,
      side: BorderSide(color: border),
      labelStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: ink),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      indicatorColor: AppColors.primarySoft,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? AppColors.primaryDark
              : muted)),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? AppColors.primaryDark
              : muted)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: AppColors.navyDeep,
      indicatorColor: AppColors.primary,
      selectedIconTheme: const IconThemeData(color: AppColors.navy),
      unselectedIconTheme:
          const IconThemeData(color: Color(0xFFB9C9DB), size: 24),
      selectedLabelTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w800,
          fontSize: 13.5,
          color: Colors.white),
      unselectedLabelTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
          color: const Color(0xFFB9C9DB)),
      minWidth: 88,
      minExtendedWidth: 268,
      groupAlignment: -1,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.navy,
      elevation: 4,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md)),
      extendedTextStyle: TextStyle(
          fontFamily: 'Cairo', fontSize: 15, fontWeight: FontWeight.w800),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.navy : null),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.primary : null),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: muted,
      titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: ink),
      subtitleTextStyle:
          TextStyle(fontFamily: 'Cairo', fontSize: 13, color: muted),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md)),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.navy,
      contentTextStyle: TextStyle(
          fontFamily: 'Cairo',
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md)),
      insetPadding: const EdgeInsets.all(16),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl)),
      titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: ink),
      contentTextStyle: TextStyle(
          fontFamily: 'Cairo', fontSize: 14.5, color: muted, height: 1.6),
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: AppColors.primary),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStateProperty.all(TextStyle(
            fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w700)),
        shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: radius)),
      ),
    ),
  );
}
