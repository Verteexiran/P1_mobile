import 'package:flutter/material.dart';

import 'tokens.dart';

/// The app ships both palettes. [buildAppTheme] selects the tokens by
/// [isDarkMode] and exposes them via [ThemeData.extensions] so widgets
/// reading `context.tokens` recolor instantly on toggle.
ThemeData buildAppTheme({required bool isDarkMode}) {
  final AppThemeTokens t = isDarkMode ? darkThemeTokens() : lightThemeTokens();
  final ColorScheme scheme = isDarkMode
      ? ColorScheme.dark(
          primary: t.primary,
          onPrimary: t.background,
          primaryContainer: t.primarySoft,
          onPrimaryContainer: t.text,
          secondary: t.success,
          onSecondary: t.background,
          tertiary: t.berry,
          onTertiary: t.text,
          error: t.error,
          onError: t.text,
          surface: t.surface,
          onSurface: t.text,
          surfaceContainerHighest: t.surfaceElevated,
          onSurfaceVariant: t.textMuted,
          outline: t.outline,
          outlineVariant: t.outlineStrong,
        )
      : ColorScheme.light(
          primary: t.primary,
          onPrimary: const Color(0xFFFFFFFF),
          primaryContainer: t.primarySoft,
          onPrimaryContainer: t.text,
          secondary: t.success,
          onSecondary: const Color(0xFFFFFFFF),
          tertiary: t.berry,
          onTertiary: const Color(0xFFFFFFFF),
          error: t.error,
          onError: const Color(0xFFFFFFFF),
          surface: t.surface,
          onSurface: t.text,
          surfaceContainerHighest: t.surfaceElevated,
          onSurfaceVariant: t.textMuted,
          outline: t.outline,
          outlineVariant: t.outlineStrong,
        );

  TextStyle ink(TextStyle s, Color c) => s.copyWith(color: c);
  final TextTheme textTheme = TextTheme(
    displayLarge: ink(AppTypeScale.h1, t.text),
    displayMedium: ink(AppTypeScale.h2, t.text),
    displaySmall: ink(AppTypeScale.h3, t.text),
    headlineMedium: ink(AppTypeScale.h2, t.text),
    headlineSmall: ink(AppTypeScale.h3, t.text),
    titleLarge: ink(AppTypeScale.h3, t.text),
    titleMedium: ink(AppTypeScale.bodyMedium, t.text),
    bodyLarge: ink(AppTypeScale.body, t.text),
    bodyMedium: ink(AppTypeScale.small, t.textMuted),
    bodySmall: ink(AppTypeScale.caption, t.textSubtle),
    labelLarge: ink(AppTypeScale.bodyMedium, t.text),
    labelMedium: ink(AppTypeScale.smallMedium, t.textMuted),
    labelSmall: ink(AppTypeScale.caption, t.textSubtle),
  );

  return AppTheme.buildFromTokens(t, scheme, textTheme, isDarkMode);
}

/// Backwards-compatible accessors over [buildAppTheme].
class AppTheme {
  const AppTheme._();

  static ThemeData get dark => buildAppTheme(isDarkMode: true);

  static ThemeData get light => buildAppTheme(isDarkMode: false);

  static ThemeData buildFromTokens(
    AppThemeTokens t,
    ColorScheme scheme,
    TextTheme textTheme,
    bool isDarkMode,
  ) {
    return ThemeData(
      useMaterial3: true,
      brightness: isDarkMode ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      fontFamily: AppTypeScale.fontFamily,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      extensions: <ThemeExtension<dynamic>>[t],
    ).copyWith(
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.primary,
        selectionColor: t.primarySoft,
        selectionHandleColor: t.primary,
      ),
      dividerTheme: DividerThemeData(
        color: t.outline,
        thickness: AppSizes.borderWidth,
        space: AppSizes.borderWidth,
      ),
      iconTheme: IconThemeData(color: t.textMuted, size: 24),
      appBarTheme: AppBarTheme(
        backgroundColor: t.background,
        foregroundColor: t.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypeScale.h3.copyWith(color: t.text),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: t.surfaceElevated,
        modalBarrierColor: t.scrim,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.modal),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        barrierColor: t.scrim,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.modal)),
        ),
        titleTextStyle: AppTypeScale.h3.copyWith(color: t.text),
        contentTextStyle: AppTypeScale.body.copyWith(color: t.text),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.surfaceElevated,
        contentTextStyle: AppTypeScale.small.copyWith(color: t.text),
        actionTextColor: t.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surfaceSunken,
        hintStyle: AppTypeScale.body.copyWith(color: t.textMuted),
        labelStyle: AppTypeScale.small.copyWith(color: t.textMuted),
        helperStyle: AppTypeScale.caption.copyWith(color: t.textSubtle),
        errorStyle: AppTypeScale.caption.copyWith(color: t.error),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.textField),
          ),
          borderSide: BorderSide(color: t.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.textField),
          ),
          borderSide: BorderSide(color: t.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.textField),
          ),
          borderSide: BorderSide(color: t.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.textField),
          ),
          borderSide: BorderSide(color: t.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.textField),
          ),
          borderSide: BorderSide(color: t.error, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: t.primarySoft,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? t.primary
                : t.textSubtle,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return selected
              ? AppTypeScale.caption.copyWith(
                  color: t.primary,
                  fontWeight: FontWeight.w500,
                )
              : AppTypeScale.caption.copyWith(color: t.textSubtle);
        }),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: t.surfaceElevated,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.chip)),
        ),
        textStyle: AppTypeScale.caption.copyWith(color: t.text),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.primary,
        linearTrackColor: t.surfaceSunken,
        circularTrackColor: t.surfaceSunken,
      ),
    );
  }
}
