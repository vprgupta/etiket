import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tokens.dart';

class RsTheme {
  RsTheme._();

  static ThemeData light({Color seedColor = RsColors.volcanic}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
      primary: RsColors.volcanic,
      onPrimary: Colors.white,
      primaryContainer: RsColors.iceBlue,
      onPrimaryContainer: RsColors.volcanic,
      secondary: RsColors.signalOrange,
      onSecondary: Colors.white,
      secondaryContainer: RsColors.signalOrangeSoft,
      onSecondaryContainer: RsColors.volcanic,
      surface: RsColors.surface,
      onSurface: RsColors.ink,
      error: RsColors.error,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: RsColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: RsColors.surface,
        foregroundColor: RsColors.ink,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: RsColors.ink,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: RsColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RsRadii.lg),
          side: const BorderSide(color: RsColors.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFC4E2E5),
        checkmarkColor: RsColors.volcanic,
        labelStyle: const TextStyle(
          color: RsColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: RsColors.volcanic,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        side: const BorderSide(color: RsColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RsRadii.pill),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? Colors.white
                : RsColors.inkMuted),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? RsColors.signalOrange
                : RsColors.surfaceAlt),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: RsColors.signalOrange,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RsRadii.lg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RsColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(RsRadii.md),
          borderSide: const BorderSide(color: RsColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(RsRadii.md),
          borderSide: const BorderSide(color: RsColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(RsRadii.md),
          borderSide: const BorderSide(color: RsColors.volcanic, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: RsColors.signalOrange,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RsRadii.md),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: RsColors.volcanic,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: RsColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RsRadii.md),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: RsColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: RsColors.iceBlue.withValues(alpha: 0.45),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? RsColors.volcanic : RsColors.inkMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? RsColors.volcanic : RsColors.inkMuted,
          );
        }),
      ),
    );
  }
}
