import 'package:flutter/material.dart';

import 'tokens.dart';

/// The app is dark only. A light theme is not provided on purpose: the
/// whole surface palette is designed for dark backgrounds.
class AppTheme {
  const AppTheme._();

  static const ColorScheme colorScheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.background,
    primaryContainer: AppColors.primarySoft,
    onPrimaryContainer: AppColors.text,
    secondary: AppColors.success,
    onSecondary: AppColors.background,
    tertiary: AppColors.berry,
    onTertiary: AppColors.text,
    error: AppColors.error,
    onError: AppColors.text,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    surfaceContainerHighest: AppColors.surfaceElevated,
    onSurfaceVariant: AppColors.textMuted,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineStrong,
  );

  static const TextTheme textTheme = TextTheme(
    displayLarge: AppTypeScale.h1,
    displayMedium: AppTypeScale.h2,
    displaySmall: AppTypeScale.h3,
    headlineMedium: AppTypeScale.h2,
    headlineSmall: AppTypeScale.h3,
    titleLarge: AppTypeScale.h3,
    titleMedium: AppTypeScale.bodyMedium,
    bodyLarge: AppTypeScale.body,
    bodyMedium: AppTypeScale.small,
    bodySmall: AppTypeScale.caption,
    labelLarge: AppTypeScale.bodyMedium,
    labelMedium: AppTypeScale.smallMedium,
    labelSmall: AppTypeScale.caption,
  );

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      fontFamily: AppTypeScale.fontFamily,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
    ).copyWith(
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.primary,
        selectionColor: AppColors.primarySoft,
        selectionHandleColor: AppColors.primary,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outline,
        thickness: AppSizes.borderWidth,
        space: AppSizes.borderWidth,
      ),
      iconTheme: const IconThemeData(color: AppColors.textMuted, size: 24),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypeScale.h3,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surfaceElevated,
        modalBarrierColor: AppColors.scrim,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.modal),
          ),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.scrim,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.modal)),
        ),
        titleTextStyle: AppTypeScale.h3,
        contentTextStyle: AppTypeScale.body,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: AppTypeScale.small,
        actionTextColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceSunken,
        hintStyle: AppTypeScale.body,
        labelStyle: AppTypeScale.small,
        helperStyle: AppTypeScale.caption,
        errorStyle: AppTypeScale.caption,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.textField)),
          borderSide: BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.textField)),
          borderSide: BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.textField)),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.textField)),
          borderSide: BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.textField)),
          borderSide: BorderSide(color: AppColors.error, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primarySoft,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.textSubtle,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return selected
              ? AppTypeScale.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                )
              : AppTypeScale.caption.copyWith(color: AppColors.textSubtle);
        }),
      ),
      tooltipTheme: const TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.chip)),
        ),
        textStyle: AppTypeScale.caption,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.surfaceSunken,
        circularTrackColor: AppColors.surfaceSunken,
      ),
    );
  }
}
