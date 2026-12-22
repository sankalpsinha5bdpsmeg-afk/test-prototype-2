import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';

class AppTheme {
  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.darkMint,
        secondary: AppColors.coral,
        surface: AppColors.darkSurface,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: AppColors.darkTextPrimary),
        bodyMedium: TextStyle(color: AppColors.darkTextPrimary),
      ),
    );
  }

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary: AppColors.lightTeal,
        secondary: AppColors.coral,
        surface: AppColors.lightSurface,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: AppColors.lightNavy),
        bodyMedium: TextStyle(color: AppColors.lightNavy),
      ),
    );
  }
}

/// Provides smooth WhatsApp/Discord-like parabolic stretch overscroll physics
class ParabolicScrollBehavior extends MaterialScrollBehavior {
  const ParabolicScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return StretchingOverscrollIndicator(
      axisDirection: details.direction,
      child: child,
    );
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const AlwaysScrollableScrollPhysics(
      parent: ClampingScrollPhysics(),
    );
  }
}
