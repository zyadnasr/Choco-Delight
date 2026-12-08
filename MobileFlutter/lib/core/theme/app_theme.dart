import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  // Measured from the Figma AR Light Splash/Home frames.
  static const cocoa = Color(0xFF4B2616);
  static const cocoaDark = Color(0xFF24150D);
  static const ink = Color(0xFF2C1D15);
  static const muted = Color(0xFF806D60);
  static const border = Color(0x294B2616);
  static const cream = Color(0xFFF9F5ED);
  static const surfaceLight = Color(0xFFFFFDF8);
  static const surfaceRaisedLight = Color(0xFFF4EBDC);
  static const surfaceDark = Color(0xFF241A15);
  static const onDark = Color(0xFFFFF8EF);
  static const mutedDark = Color(0xFFC4B1A4);
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const pageHorizontal = 24.0;
  static const pageTop = 16.0;
  static const pageBottom = 100.0;
  static const component = 14.0;
}

abstract final class AppRadii {
  static const card = 16.0;
  static const control = 12.0;
  static const soft = 18.0;
  static const shell = 24.0;
  static const pill = 999.0;
}

abstract final class AppTypography {
  static TextTheme build({required bool dark}) {
    final foreground = dark ? AppColors.onDark : AppColors.ink;
    final muted = dark ? AppColors.mutedDark : AppColors.muted;
    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: 'Arial',
        fontSize: 30,
        height: 1.12,
        fontWeight: FontWeight.w800,
        color: foreground,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'Arial',
        fontSize: 24,
        height: 1.2,
        fontWeight: FontWeight.w800,
        color: foreground,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Arial',
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w800,
        color: foreground,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Arial',
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: foreground,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'Arial',
        fontSize: 15,
        height: 1.45,
        color: foreground,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Arial',
        fontSize: 13,
        height: 1.4,
        color: muted,
      ),
      labelLarge: TextStyle(
        fontFamily: 'Arial',
        fontSize: 13,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: foreground,
      ),
      labelMedium: TextStyle(
        fontFamily: 'Arial',
        fontSize: 11,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: muted,
      ),
    );
  }
}

abstract final class AppTheme {
  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      fontFamily: 'Arial',
      textTheme: AppTypography.build(dark: dark),
      scaffoldBackgroundColor: dark ? AppColors.surfaceDark : AppColors.cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.cocoa,
        brightness: brightness,
        primary: dark ? const Color(0xFFD9A77A) : AppColors.cocoa,
        surface: dark ? AppColors.surfaceDark : AppColors.surfaceLight,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? AppColors.surfaceDark : AppColors.surfaceLight,
        foregroundColor: dark ? AppColors.onDark : AppColors.ink,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: dark
            ? AppColors.surfaceDark.withValues(alpha: 0.72)
            : AppColors.surfaceLight.withValues(alpha: 0.72),
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: dark
            ? Colors.black.withValues(alpha: 0.30)
            : Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(
            color: dark
                ? AppColors.border.withValues(alpha: 0.45)
                : AppColors.border,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark
            ? AppColors.surfaceRaisedLight.withValues(alpha: 0.18)
            : AppColors.surfaceRaisedLight,
        hintStyle: TextStyle(
          color: dark ? AppColors.mutedDark : AppColors.muted,
        ),
        prefixIconColor: dark ? AppColors.mutedDark : AppColors.muted,
        suffixIconColor: dark ? AppColors.mutedDark : AppColors.muted,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(
            color: dark
                ? AppColors.border.withValues(alpha: 0.55)
                : AppColors.border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(
            color: dark ? AppColors.onDark : AppColors.cocoa,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: dark
            ? AppColors.border.withValues(alpha: 0.55)
            : AppColors.border,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(
          dark ? AppColors.onDark : AppColors.cocoa,
        ),
        trackColor: WidgetStatePropertyAll(
          dark
              ? AppColors.surfaceRaisedLight.withValues(alpha: 0.35)
              : AppColors.surfaceRaisedLight,
        ),
      ),
    );
  }
}
