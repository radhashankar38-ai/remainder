import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens extracted from the Pulse / REMAINDER Material 3 Stitch mockups.
abstract final class AppColors {
  // Category monochrome swatch scale
  static const Color catPersonal = Color(0xFFFFFFFF);
  static const Color catWork = Color(0xFFD4D4D4);
  static const Color catHealth = Color(0xFFA3A3A3);
  static const Color catErrands = Color(0xFF737373);

  // Tints
  static const Color errorTintLight = Color(0xFFFFEDEA);
  static const Color errorTintDark = Color(0xFF1F0909);
  static const Color warningTintLight = Color(0xFFFFEDE3);
  static const Color warningTintDark = Color(0xFF1C1206);
  static const Color successTintLight = Color(0xFFE6F7EB);
  static const Color successTintDark = Color(0xFF071A0E);

  // Light Palette
  static const Color lightPrimary = Color(0xFF111111);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFE5E5E5);
  static const Color lightOnPrimaryContainer = Color(0xFF111111);
  static const Color lightSecondary = Color(0xFF525252);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFF0F0F0);
  static const Color lightOnSecondaryContainer = Color(0xFF262626);
  static const Color lightTertiary = Color(0xFF404040);
  static const Color lightOnTertiary = Color(0xFFFFFFFF);
  static const Color lightTertiaryContainer = Color(0xFFE5E5E5);
  static const Color lightOnTertiaryContainer = Color(0xFF171717);
  static const Color lightError = Color(0xFFB91C1C);
  static const Color lightOnError = Color(0xFFFFFFFF);
  static const Color lightErrorContainer = Color(0xFFFEE2E2);
  static const Color lightOnErrorContainer = Color(0xFF7F1D1D);
  static const Color lightBackground = Color(0xFFFAFAFA);
  static const Color lightOnBackground = Color(0xFF111111);
  static const Color lightSurface = Color(0xFFFAFAFA);
  static const Color lightSurfaceDim = Color(0xFFE5E5E5);
  static const Color lightSurfaceBright = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLow = Color(0xFFF5F5F5);
  static const Color lightSurfaceContainer = Color(0xFFEFEFEF);
  static const Color lightSurfaceContainerHigh = Color(0xFFE5E5E5);
  static const Color lightSurfaceContainerHighest = Color(0xFFD4D4D4);
  static const Color lightOnSurface = Color(0xFF111111);
  static const Color lightSurfaceVariant = Color(0xFFE5E5E5);
  static const Color lightOnSurfaceVariant = Color(0xFF525252);
  static const Color lightOutline = Color(0xFF737373);
  static const Color lightOutlineVariant = Color(0xFFD4D4D4);
  static const Color lightInverseSurface = Color(0xFF111111);
  static const Color lightInverseOnSurface = Color(0xFFF5F5F5);
  static const Color lightInversePrimary = Color(0xFFFFFFFF);
  static const Color lightWarning = Color(0xFF92400E);
  static const Color lightOnWarning = Color(0xFFFFFFFF);
  static const Color lightWarningContainer = Color(0xFFFEF3C7);
  static const Color lightOnWarningContainer = Color(0xFF78350F);
  static const Color lightSuccess = Color(0xFF15803D);
  static const Color lightOnSuccess = Color(0xFFFFFFFF);
  static const Color lightSuccessContainer = Color(0xFFDCFCE7);
  static const Color lightOnSuccessContainer = Color(0xFF14532D);

  // Dark AMOLED Palette
  static const Color darkPrimary = Color(0xFFFFFFFF);
  static const Color darkOnPrimary = Color(0xFF000000);
  static const Color darkPrimaryContainer = Color(0xFF222222);
  static const Color darkOnPrimaryContainer = Color(0xFFFFFFFF);
  static const Color darkSecondary = Color(0xFFD4D4D4);
  static const Color darkOnSecondary = Color(0xFF000000);
  static const Color darkSecondaryContainer = Color(0xFF1A1A1A);
  static const Color darkOnSecondaryContainer = Color(0xFFE5E5E5);
  static const Color darkTertiary = Color(0xFFA3A3A3);
  static const Color darkOnTertiary = Color(0xFF000000);
  static const Color darkTertiaryContainer = Color(0xFF262626);
  static const Color darkOnTertiaryContainer = Color(0xFFF5F5F5);
  static const Color darkError = Color(0xFFFF7B72);
  static const Color darkOnError = Color(0xFF1A0000);
  static const Color darkErrorContainer = Color(0xFF3D0A0A);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
  static const Color darkBackground = Color(0xFF000000);
  static const Color darkOnBackground = Color(0xFFF5F5F5);
  static const Color darkSurface = Color(0xFF000000);
  static const Color darkSurfaceDim = Color(0xFF000000);
  static const Color darkSurfaceBright = Color(0xFF1F1F1F);
  static const Color darkSurfaceContainerLowest = Color(0xFF080808);
  static const Color darkSurfaceContainerLow = Color(0xFF0E0E0E);
  static const Color darkSurfaceContainer = Color(0xFF141414);
  static const Color darkSurfaceContainerHigh = Color(0xFF1C1C1C);
  static const Color darkSurfaceContainerHighest = Color(0xFF262626);
  static const Color darkOnSurface = Color(0xFFF5F5F5);
  static const Color darkSurfaceVariant = Color(0xFF181818);
  static const Color darkOnSurfaceVariant = Color(0xFFA3A3A3);
  static const Color darkOutline = Color(0xFF737373);
  static const Color darkOutlineVariant = Color(0xFF2B2B2B);
  static const Color darkInverseSurface = Color(0xFFFFFFFF);
  static const Color darkInverseOnSurface = Color(0xFF0A0A0A);
  static const Color darkInversePrimary = Color(0xFF000000);
  static const Color darkWarning = Color(0xFFFFB77D);
  static const Color darkOnWarning = Color(0xFF261200);
  static const Color darkWarningContainer = Color(0xFF331A00);
  static const Color darkOnWarningContainer = Color(0xFFFFDCC3);
  static const Color darkSuccess = Color(0xFF79DB8D);
  static const Color darkOnSuccess = Color(0xFF00210A);
  static const Color darkSuccessContainer = Color(0xFF0A2E14);
  static const Color darkOnSuccessContainer = Color(0xFFB8F5C4);

  // E-ink / surface specialty colors
  static const Color darkEinkCard = Color(0xFF0D0D0D);
  static const Color darkEinkSheet = Color(0xFF0A0A0A);
  static const Color darkEinkNav = Color(0xEB0E0E0E); // rgba(14,14,14,0.92)
  static const Color lightEinkNav = Color(0xEBFFFFFF);
}

abstract final class AppRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double sheet = 28;
  static const double floatingNav = 36;
  static const double full = 9999;

  static const BorderRadius borderSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius borderMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius borderLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius borderXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius borderSheetTop = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
  static const BorderRadius borderFloatingNav = BorderRadius.all(
    Radius.circular(floatingNav),
  );
  static const BorderRadius borderFull = BorderRadius.all(
    Radius.circular(full),
  );
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double s12 = 12;
  static const double md = 16;
  static const double s20 = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double pageMargin = 20;
  static const double navHeight = 80;
}

abstract final class AppDurations {
  static const Duration stateChange = Duration(milliseconds: 180);
  static const Duration tabSwitch = Duration(milliseconds: 240);
  static const Duration sheetEnter = Duration(milliseconds: 280);
  static const Duration sheetExit = Duration(milliseconds: 200);
}

abstract final class AppCurves {
  static const Curve emphasized = Curves.easeOutCubic;
  static const Curve snappy = Curves.easeOutQuart;
}

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.errorTint,
    required this.warningTint,
    required this.successTint,
    required this.urgentCard,
    required this.onUrgentCard,
    required this.heroCard,
    required this.onHeroCard,
    required this.onHeroMuted,
    required this.heroProgressTrack,
    required this.heroProgressFill,
    required this.einkCard,
    required this.einkSheet,
    required this.einkNav,
    required this.einkNavBorder,
  });

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color errorTint;
  final Color warningTint;
  final Color successTint;
  final Color urgentCard;
  final Color onUrgentCard;
  final Color heroCard;
  final Color onHeroCard;
  final Color onHeroMuted;
  final Color heroProgressTrack;
  final Color heroProgressFill;
  final Color einkCard;
  final Color einkSheet;
  final Color einkNav;
  final Color einkNavBorder;

  static const AppSemanticColors dark = AppSemanticColors(
    warning: AppColors.darkWarning,
    onWarning: AppColors.darkOnWarning,
    warningContainer: AppColors.darkWarningContainer,
    onWarningContainer: AppColors.darkOnWarningContainer,
    success: AppColors.darkSuccess,
    onSuccess: AppColors.darkOnSuccess,
    successContainer: AppColors.darkSuccessContainer,
    onSuccessContainer: AppColors.darkOnSuccessContainer,
    errorTint: AppColors.errorTintDark,
    warningTint: AppColors.warningTintDark,
    successTint: AppColors.successTintDark,
    urgentCard: AppColors.lightError,
    onUrgentCard: AppColors.lightOnError,
    heroCard: AppColors.darkPrimary,
    onHeroCard: AppColors.darkOnPrimary,
    onHeroMuted: AppColors.lightOnSurfaceVariant,
    heroProgressTrack: AppColors.lightSurfaceDim,
    heroProgressFill: AppColors.lightPrimary,
    einkCard: AppColors.darkEinkCard,
    einkSheet: AppColors.darkEinkSheet,
    einkNav: AppColors.darkEinkNav,
    einkNavBorder: AppColors.darkOutlineVariant,
  );

  static const AppSemanticColors light = AppSemanticColors(
    warning: AppColors.lightWarning,
    onWarning: AppColors.lightOnWarning,
    warningContainer: AppColors.lightWarningContainer,
    onWarningContainer: AppColors.lightOnWarningContainer,
    success: AppColors.lightSuccess,
    onSuccess: AppColors.lightOnSuccess,
    successContainer: AppColors.lightSuccessContainer,
    onSuccessContainer: AppColors.lightOnSuccessContainer,
    errorTint: AppColors.errorTintLight,
    warningTint: AppColors.warningTintLight,
    successTint: AppColors.successTintLight,
    urgentCard: AppColors.lightError,
    onUrgentCard: AppColors.lightOnError,
    heroCard: AppColors.lightPrimary,
    onHeroCard: AppColors.lightOnPrimary,
    onHeroMuted: AppColors.darkOnSurfaceVariant,
    heroProgressTrack: AppColors.darkSurfaceContainerHighest,
    heroProgressFill: AppColors.darkPrimary,
    einkCard: AppColors.lightSurfaceContainerLowest,
    einkSheet: AppColors.lightSurfaceContainerLowest,
    einkNav: AppColors.lightEinkNav,
    einkNavBorder: AppColors.lightOutlineVariant,
  );

  @override
  AppSemanticColors copyWith({
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? errorTint,
    Color? warningTint,
    Color? successTint,
    Color? urgentCard,
    Color? onUrgentCard,
    Color? heroCard,
    Color? onHeroCard,
    Color? onHeroMuted,
    Color? heroProgressTrack,
    Color? heroProgressFill,
    Color? einkCard,
    Color? einkSheet,
    Color? einkNav,
    Color? einkNavBorder,
  }) {
    return AppSemanticColors(
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      errorTint: errorTint ?? this.errorTint,
      warningTint: warningTint ?? this.warningTint,
      successTint: successTint ?? this.successTint,
      urgentCard: urgentCard ?? this.urgentCard,
      onUrgentCard: onUrgentCard ?? this.onUrgentCard,
      heroCard: heroCard ?? this.heroCard,
      onHeroCard: onHeroCard ?? this.onHeroCard,
      onHeroMuted: onHeroMuted ?? this.onHeroMuted,
      heroProgressTrack: heroProgressTrack ?? this.heroProgressTrack,
      heroProgressFill: heroProgressFill ?? this.heroProgressFill,
      einkCard: einkCard ?? this.einkCard,
      einkSheet: einkSheet ?? this.einkSheet,
      einkNav: einkNav ?? this.einkNav,
      einkNavBorder: einkNavBorder ?? this.einkNavBorder,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      errorTint: Color.lerp(errorTint, other.errorTint, t)!,
      warningTint: Color.lerp(warningTint, other.warningTint, t)!,
      successTint: Color.lerp(successTint, other.successTint, t)!,
      urgentCard: Color.lerp(urgentCard, other.urgentCard, t)!,
      onUrgentCard: Color.lerp(onUrgentCard, other.onUrgentCard, t)!,
      heroCard: Color.lerp(heroCard, other.heroCard, t)!,
      onHeroCard: Color.lerp(onHeroCard, other.onHeroCard, t)!,
      onHeroMuted: Color.lerp(onHeroMuted, other.onHeroMuted, t)!,
      heroProgressTrack: Color.lerp(
        heroProgressTrack,
        other.heroProgressTrack,
        t,
      )!,
      heroProgressFill: Color.lerp(
        heroProgressFill,
        other.heroProgressFill,
        t,
      )!,
      einkCard: Color.lerp(einkCard, other.einkCard, t)!,
      einkSheet: Color.lerp(einkSheet, other.einkSheet, t)!,
      einkNav: Color.lerp(einkNav, other.einkNav, t)!,
      einkNavBorder: Color.lerp(einkNavBorder, other.einkNavBorder, t)!,
    );
  }
}

extension AppThemeContextExtension on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.dark;
}

abstract final class AppTypography {
  static TextStyle displayLg(Color color) => GoogleFonts.changaOne(
        fontSize: 40,
        height: 44 / 40,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle displayLgMobile(Color color) => GoogleFonts.changaOne(
        fontSize: 34,
        height: 38 / 34,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle heroNumber(Color color) => GoogleFonts.changaOne(
        fontSize: 56,
        height: 1.0,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w400,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle monoSm(Color color) => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextTheme buildTextTheme(Color primary, Color muted) {
    return TextTheme(
      displayLarge: displayLg(primary),
      displayMedium: displayLgMobile(primary),
      displaySmall: GoogleFonts.changaOne(
        fontSize: 28,
        height: 32 / 28,
        fontWeight: FontWeight.w400,
        color: primary,
      ),
      headlineLarge: GoogleFonts.plusJakartaSans(
        fontSize: 28,
        height: 32 / 28,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      headlineMedium: GoogleFonts.plusJakartaSans(
        fontSize: 22,
        height: 28 / 22,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      headlineSmall: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        height: 24 / 18,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        height: 24 / 18,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        height: 22 / 16,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleSmall: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      bodyLarge: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        height: 24 / 16,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: primary,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w400,
        color: primary,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w400,
        color: muted,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelMedium: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelSmall: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        height: 14 / 12,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w600,
        color: muted,
      ),
    );
  }
}

abstract final class AppTheme {
  static ThemeData get darkTheme {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.darkOnPrimary,
      primaryContainer: AppColors.darkPrimaryContainer,
      onPrimaryContainer: AppColors.darkOnPrimaryContainer,
      secondary: AppColors.darkSecondary,
      onSecondary: AppColors.darkOnSecondary,
      secondaryContainer: AppColors.darkSecondaryContainer,
      onSecondaryContainer: AppColors.darkOnSecondaryContainer,
      tertiary: AppColors.darkTertiary,
      onTertiary: AppColors.darkOnTertiary,
      tertiaryContainer: AppColors.darkTertiaryContainer,
      onTertiaryContainer: AppColors.darkOnTertiaryContainer,
      error: AppColors.darkError,
      onError: AppColors.darkOnError,
      errorContainer: AppColors.darkErrorContainer,
      onErrorContainer: AppColors.darkOnErrorContainer,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkOnSurface,
      surfaceDim: AppColors.darkSurfaceDim,
      surfaceBright: AppColors.darkSurfaceBright,
      surfaceContainerLowest: AppColors.darkSurfaceContainerLowest,
      surfaceContainerLow: AppColors.darkSurfaceContainerLow,
      surfaceContainer: AppColors.darkSurfaceContainer,
      surfaceContainerHigh: AppColors.darkSurfaceContainerHigh,
      surfaceContainerHighest: AppColors.darkSurfaceContainerHighest,
      onSurfaceVariant: AppColors.darkOnSurfaceVariant,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkOutlineVariant,
      inverseSurface: AppColors.darkInverseSurface,
      onInverseSurface: AppColors.darkInverseOnSurface,
      inversePrimary: AppColors.darkInversePrimary,
    );

    final textTheme = AppTypography.buildTextTheme(
      AppColors.darkOnSurface,
      AppColors.darkOnSurfaceVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      textTheme: textTheme,
      extensions: const [AppSemanticColors.dark],
      dividerColor: AppColors.darkOutlineVariant,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceContainer,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.darkOnSurfaceVariant.withValues(alpha: 0.7),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.s12,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppRadii.borderMd,
          borderSide: BorderSide(color: AppColors.darkOutlineVariant),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadii.borderMd,
          borderSide: BorderSide(color: AppColors.darkOutlineVariant),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadii.borderMd,
          borderSide: BorderSide(color: AppColors.darkPrimary, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.darkSurfaceContainerHighest,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.darkOnSurface,
        ),
        actionTextColor: AppColors.darkPrimary,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.borderMd),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkEinkSheet,
        modalBackgroundColor: AppColors.darkEinkSheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.borderSheetTop),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.darkSurfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.borderXl),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }

  static ThemeData get lightTheme {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.lightPrimary,
      onPrimary: AppColors.lightOnPrimary,
      primaryContainer: AppColors.lightPrimaryContainer,
      onPrimaryContainer: AppColors.lightOnPrimaryContainer,
      secondary: AppColors.lightSecondary,
      onSecondary: AppColors.lightOnSecondary,
      secondaryContainer: AppColors.lightSecondaryContainer,
      onSecondaryContainer: AppColors.lightOnSecondaryContainer,
      tertiary: AppColors.lightTertiary,
      onTertiary: AppColors.lightOnTertiary,
      tertiaryContainer: AppColors.lightTertiaryContainer,
      onTertiaryContainer: AppColors.lightOnTertiaryContainer,
      error: AppColors.lightError,
      onError: AppColors.lightOnError,
      errorContainer: AppColors.lightErrorContainer,
      onErrorContainer: AppColors.lightOnErrorContainer,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightOnSurface,
      surfaceDim: AppColors.lightSurfaceDim,
      surfaceBright: AppColors.lightSurfaceBright,
      surfaceContainerLowest: AppColors.lightSurfaceContainerLowest,
      surfaceContainerLow: AppColors.lightSurfaceContainerLow,
      surfaceContainer: AppColors.lightSurfaceContainer,
      surfaceContainerHigh: AppColors.lightSurfaceContainerHigh,
      surfaceContainerHighest: AppColors.lightSurfaceContainerHighest,
      onSurfaceVariant: AppColors.lightOnSurfaceVariant,
      outline: AppColors.lightOutline,
      outlineVariant: AppColors.lightOutlineVariant,
      inverseSurface: AppColors.lightInverseSurface,
      onInverseSurface: AppColors.lightInverseOnSurface,
      inversePrimary: AppColors.lightInversePrimary,
    );

    final textTheme = AppTypography.buildTextTheme(
      AppColors.lightOnSurface,
      AppColors.lightOnSurfaceVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.lightBackground,
      textTheme: textTheme,
      extensions: const [AppSemanticColors.light],
      dividerColor: AppColors.lightOutlineVariant,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurfaceContainerLowest,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.lightOnSurfaceVariant.withValues(alpha: 0.7),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.s12,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppRadii.borderMd,
          borderSide: BorderSide(color: AppColors.lightOutlineVariant),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadii.borderMd,
          borderSide: BorderSide(color: AppColors.lightOutlineVariant),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadii.borderMd,
          borderSide: BorderSide(color: AppColors.lightPrimary, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.lightInverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.lightInverseOnSurface,
        ),
        actionTextColor: AppColors.lightInversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.borderMd),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightSurfaceContainerLowest,
        modalBackgroundColor: AppColors.lightSurfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.borderSheetTop),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.lightSurfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.borderXl),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
