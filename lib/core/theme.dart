import 'package:flutter/material.dart';

/// One simple, consistent theme for the whole app.
/// Deep emerald + dark ink + warm amber: modern, high-contrast,
/// readable on small phones. Green = trust/available, orange =
/// busy/warning, grey = offline.
class AppTheme {
  AppTheme._();

  static const Color primary = Color(0xFF0B7A5A); // deep emerald
  static const Color primaryDark = Color(0xFF064E3B);
  static const Color secondary = Color(0xFF14B8A6); // teal
  static const Color ink = Color(0xFF0F1F2E); // near-black blue
  static const Color accent = Color(0xFFF59E0B); // amber
  static const Color online = Color(0xFF16A34A); // green: in the app
  static const Color available =
      Color(0xFF2563EB); // blue: switch+internet, not in app
  static const Color busy = Color(0xFFEA580C);
  static const Color offline = Color(0xFF6B7280);
  static const Color danger = Color(0xFFDC2626);
  static const Color surface = Colors.white;
  static const Color background = Color(0xFFF2F5F4);
  static const Color surfaceTint = Color(0xFFE3F2EC);

  /// Header gradient used by the splash screen and hero areas.
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B7A5A), Color(0xFF064E3B), Color(0xFF0F766E)],
  );

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      secondary: secondary,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme.copyWith(
        primary: primary,
        onPrimary: Colors.white,
        secondary: secondary,
        onSecondary: Colors.white,
        surface: surface,
        onSurface: ink,
      ),
      scaffoldBackgroundColor: background,
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: ink,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        bodyMedium: TextStyle(fontSize: 15, color: ink, height: 1.45),
        bodySmall: TextStyle(fontSize: 13, color: Color(0xFF475569)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: -0.2,
        ),
      ),
      // Button colours are pinned for EVERY state, including disabled.
      // Before this, a disabled button kept the white foreground on
      // its pale disabled background, so its label was invisible
      // (white text on a white/near-white button).
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: surfaceTint,
          disabledForegroundColor: primaryDark,
          iconColor: Colors.white,
          disabledIconColor: primaryDark,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 2,
          shadowColor: primary.withValues(alpha: 0.35),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: surfaceTint,
          disabledForegroundColor: primaryDark,
          iconColor: Colors.white,
          disabledIconColor: primaryDark,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: primaryDark,
          disabledBackgroundColor: background,
          disabledForegroundColor: const Color(0xFF475569),
          iconColor: primaryDark,
          disabledIconColor: const Color(0xFF475569),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: const BorderSide(color: primary, width: 1.5),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryDark,
          disabledForegroundColor: const Color(0xFF475569),
          iconColor: primaryDark,
          disabledIconColor: const Color(0xFF475569),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        prefixIconColor: primary,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: ink.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        margin: EdgeInsets.zero,
      ),
      // Chips pinned too: unselected = dark text on white, selected =
      // white text on emerald. secondarySelectedColor used to be
      // white, which could leave a selected chip white-on-white.
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        selectedColor: primary,
        secondarySelectedColor: primary,
        disabledColor: background,
        checkmarkColor: Colors.white,
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, color: ink),
        secondaryLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: primaryDark,
          selectedBackgroundColor: primary,
          selectedForegroundColor: Colors.white,
          disabledBackgroundColor: background,
          disabledForegroundColor: const Color(0xFF475569),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
        contentTextStyle: TextStyle(fontSize: 15, color: ink, height: 1.45),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: Colors.white,
        textStyle: TextStyle(color: ink, fontSize: 15),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
    );
  }
}
