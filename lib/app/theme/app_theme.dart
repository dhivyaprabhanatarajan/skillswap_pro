import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

class AppTheme {

  //COLOR FOR LIGHT

  static final ThemeData lightTheme = ThemeData(
    scaffoldBackgroundColor: LightColors.lightBackground,
    brightness: Brightness.light,
    colorScheme: ColorScheme.light(
      primary: LightColors.primary,
      surface: LightColors.secondarySurface,
      onSurface: LightColors.primaryText,
      secondary: LightColors.pressed,
      outline: LightColors.borders,
      onPrimary: Colors.white,
    ),

    //TYPOGRAPHY FOR LIGHT

    textTheme: TextTheme(
      displayLarge: AppTypography.heading,
      titleLarge: AppTypography.title,
      titleMedium: AppTypography.subtitle,
      bodyMedium: AppTypography.body,
      bodySmall: AppTypography.caption,
    ),

    //CARD THEME 

    cardTheme: CardThemeData(
      color: LightColors.secondarySurface,
      elevation: 1,
      margin: EdgeInsets.all(AppSpacing.md),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(
          color: LightColors.borders,
        ),
      ),
    ),
    
    //BUTTON THEMES - ELE

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: LightColors.primary,
        foregroundColor: Colors.white,
        textStyle: AppTypography.body,
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
      ),
    ),

    //BUTTON THEMES - OUT

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: LightColors.primary,
        side: BorderSide(color: LightColors.borders),
        textStyle: AppTypography.body,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
      ),
    ),

      //BUTTON THEMES - TEXT

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: LightColors.primary,
          textStyle: AppTypography.body,
        ),
      ),

      // INPUT DECORATION
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: LightColors.secondarySurface,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: LightColors.borders,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: LightColors.primary,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: Colors.red,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: Colors.red,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
        hintStyle: AppTypography.body.copyWith(
          color: LightColors.secondaryText,
        ),
        labelStyle: AppTypography.body.copyWith(
          color: LightColors.primaryText,
        ),
        errorStyle: AppTypography.caption.copyWith(
          color: Colors.red,
        ),
      ),

      //APP BAR THEMES
      appBarTheme: AppBarTheme(
        titleTextStyle: AppTypography.title,
        elevation: 0,
        backgroundColor: LightColors.lightBackground,
        foregroundColor: LightColors.primaryText,
      ),

      //BOTTOM NAVIGATIONBAR THEME
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: LightColors.lightBackground,
        selectedItemColor: LightColors.primary,
        unselectedItemColor: LightColors.secondaryText,
        selectedLabelStyle: AppTypography.caption,
        unselectedLabelStyle: AppTypography.caption,
      ),

      //FLOATING ACTION BUTTON
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: LightColors.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
      ),

      //DIVIDER THEME
      dividerTheme: DividerThemeData(
        color: LightColors.borders,
        thickness: 1,
        space: AppSpacing.md,
      ),

      //ICON THEME
      iconTheme: IconThemeData(
        color: LightColors.primaryText,
        size: 24,
      ),

      //DIALOG THEME
      dialogTheme: DialogThemeData(
        backgroundColor: LightColors.secondarySurface,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        ),
        titleTextStyle: AppTypography.title,
        contentTextStyle: AppTypography.body,
      ),
  );

//------------------------------------------------------------------

  //COLOR FOR DARK

  static final ThemeData darkTheme = ThemeData(
    scaffoldBackgroundColor: DarkColors.background,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.dark(
      primary: DarkColors.primary,
      surface: DarkColors.secondarySurface,
      onSurface: DarkColors.primaryText,
      secondary: DarkColors.pressed,
      outline: DarkColors.borders,
      onPrimary: Colors.black,
    ),

    //TYPOGRAPHY FOR DARK

    textTheme: TextTheme(
      displayLarge: AppTypography.heading,
      titleLarge: AppTypography.title,
      titleMedium: AppTypography.subtitle,
      bodyMedium: AppTypography.body,
      bodySmall: AppTypography.caption,
    ),

    //CARD THEME

    cardTheme: CardThemeData(
      color: DarkColors.secondarySurface,
      elevation: 1,
      margin: EdgeInsets.all(AppSpacing.md),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(
          color: DarkColors.borders,
        ),
      ),
    ),

    //BUTTON - ELE

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: DarkColors.primary,
        foregroundColor: Colors.black,
        textStyle: AppTypography.body,
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
      ),
    ),

    //BUTTON - OUT

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DarkColors.primary,
        side: BorderSide(color: DarkColors.borders),
        textStyle: AppTypography.body,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
      ),
    ),

    //BUTTON - TEXT

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: DarkColors.primary,
        textStyle: AppTypography.body,
      ),
    ),

    // INPUT DECORATION
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: DarkColors.secondarySurface,
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: DarkColors.borders,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: DarkColors.primary,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: Colors.red,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: Colors.red,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
      hintStyle: AppTypography.body.copyWith(
        color: DarkColors.secondaryText,
      ),
      labelStyle: AppTypography.body.copyWith(
        color: DarkColors.primaryText,
      ),
      errorStyle: AppTypography.caption.copyWith(
        color: Colors.red,
      ),
    ),

    //APP BAR THEME
    appBarTheme: AppBarTheme(
      titleTextStyle: AppTypography.title,
      elevation: 0,
      backgroundColor: DarkColors.background,
      foregroundColor: DarkColors.primaryText,
    ),

    //BOTTOM NAVIGATIONBAR THEME
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: DarkColors.background,
    selectedItemColor: DarkColors.primary,
    unselectedItemColor: DarkColors.secondaryText,
    selectedLabelStyle: AppTypography.caption,
    unselectedLabelStyle: AppTypography.caption,
  ),

    //FLOATING ACTION BUTTON
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: DarkColors.primary,
      foregroundColor: Colors.black,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
    ),

    //DIVIDER THEME
    dividerTheme: DividerThemeData(
      color: DarkColors.borders,
      thickness: 1,
      space: AppSpacing.md,
    ),

    //ICON THEME
    iconTheme: IconThemeData(
      color: DarkColors.primaryText,
      size: 24,
    ),

    //DIALOG THEME
    dialogTheme: DialogThemeData(
      backgroundColor: DarkColors.secondarySurface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
      titleTextStyle: AppTypography.title,
      contentTextStyle: AppTypography.body,
    ),
  );
}