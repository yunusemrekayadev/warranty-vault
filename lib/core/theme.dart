import 'package:flutter/material.dart';

/// Brand colors shared by the light and dark themes.
abstract final class VaultBrand {
  static const seed = Color(0xff4f46e5);
  static const indigo = Color(0xff4f46e5);
  static const violet = Color(0xff7c3aed);
  static const deepIndigo = Color(0xff312e81);
  static const deepViolet = Color(0xff5b21b6);
}

/// Semantic colors that Material's [ColorScheme] does not cover.
@immutable
class VaultPalette extends ThemeExtension<VaultPalette> {
  const VaultPalette({
    required this.success,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.danger,
    required this.dangerContainer,
    required this.heroGradient,
    required this.onHero,
  });

  final Color success;
  final Color successContainer;
  final Color warning;
  final Color warningContainer;
  final Color danger;
  final Color dangerContainer;
  final Gradient heroGradient;
  final Color onHero;

  static const light = VaultPalette(
    success: Color(0xff15803d),
    successContainer: Color(0xffdcfce7),
    warning: Color(0xffb45309),
    warningContainer: Color(0xfffef3c7),
    danger: Color(0xffdc2626),
    dangerContainer: Color(0xfffee2e2),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [VaultBrand.indigo, VaultBrand.violet],
    ),
    onHero: Colors.white,
  );

  static const dark = VaultPalette(
    success: Color(0xff4ade80),
    successContainer: Color(0xff12301f),
    warning: Color(0xfffbbf24),
    warningContainer: Color(0xff3a2a0c),
    danger: Color(0xfff87171),
    dangerContainer: Color(0xff3b1517),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [VaultBrand.deepIndigo, VaultBrand.deepViolet],
    ),
    onHero: Colors.white,
  );

  static VaultPalette of(BuildContext context) =>
      Theme.of(context).extension<VaultPalette>() ?? light;

  @override
  VaultPalette copyWith({
    Color? success,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? danger,
    Color? dangerContainer,
    Gradient? heroGradient,
    Color? onHero,
  }) => VaultPalette(
    success: success ?? this.success,
    successContainer: successContainer ?? this.successContainer,
    warning: warning ?? this.warning,
    warningContainer: warningContainer ?? this.warningContainer,
    danger: danger ?? this.danger,
    dangerContainer: dangerContainer ?? this.dangerContainer,
    heroGradient: heroGradient ?? this.heroGradient,
    onHero: onHero ?? this.onHero,
  );

  @override
  VaultPalette lerp(VaultPalette? other, double t) {
    if (other == null) return this;
    return VaultPalette(
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerContainer: Color.lerp(dangerContainer, other.dangerContainer, t)!,
      heroGradient: Gradient.lerp(heroGradient, other.heroGradient, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
    );
  }
}

ThemeData vaultTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: VaultBrand.seed,
    dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
  );
  final colorScheme = base.copyWith(
    primary: dark ? const Color(0xffa5b4fc) : VaultBrand.indigo,
    onPrimary: dark ? const Color(0xff1e1b4b) : Colors.white,
    primaryContainer: dark ? const Color(0xff2e2a6b) : const Color(0xffe0e7ff),
    onPrimaryContainer: dark
        ? const Color(0xffe0e7ff)
        : const Color(0xff1e1b4b),
    secondary: dark ? const Color(0xff5eead4) : const Color(0xff0f766e),
    tertiary: dark ? const Color(0xfffbbf24) : const Color(0xffb45309),
    surface: dark ? const Color(0xff0c0f1a) : const Color(0xfff6f7fb),
    onSurface: dark ? const Color(0xffe6e8f2) : const Color(0xff111827),
    onSurfaceVariant: dark ? const Color(0xff9aa3b8) : const Color(0xff5b6475),
    surfaceContainerLowest: dark ? const Color(0xff0a0d16) : Colors.white,
    surfaceContainerLow: dark ? const Color(0xff131827) : Colors.white,
    surfaceContainer: dark ? const Color(0xff181e2f) : const Color(0xffeff1f8),
    surfaceContainerHigh: dark
        ? const Color(0xff1e2538)
        : const Color(0xffe9ecf5),
    surfaceContainerHighest: dark
        ? const Color(0xff252d42)
        : const Color(0xffe3e7f1),
    outline: dark ? const Color(0xff4a5368) : const Color(0xffc5cad6),
    outlineVariant: dark ? const Color(0xff262e42) : const Color(0xffe3e6ef),
  );

  final radius = BorderRadius.circular(16);
  final baseText =
      (dark ? Typography.material2021().white : Typography.material2021().black)
          .apply(
            bodyColor: colorScheme.onSurface,
            displayColor: colorScheme.onSurface,
          );
  final textTheme = baseText.copyWith(
    headlineMedium: baseText.headlineMedium?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    ),
    headlineSmall: baseText.headlineSmall?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
    ),
    titleLarge: baseText.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    ),
    titleMedium: baseText.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    titleSmall: baseText.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    labelLarge: baseText.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    ),
  );

  const buttonSize = Size(64, 52);
  final buttonShape = RoundedRectangleBorder(borderRadius: radius);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: colorScheme.surface,
    extensions: [dark ? VaultPalette.dark : VaultPalette.light],
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: colorScheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark
          ? colorScheme.surfaceContainerHigh
          : colorScheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      prefixIconColor: colorScheme.onSurfaceVariant,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.error, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: textTheme.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 22),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: textTheme.labelLarge,
        side: BorderSide(color: colorScheme.outline),
        padding: const EdgeInsets.symmetric(horizontal: 20),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: buttonShape,
        textStyle: textTheme.labelLarge,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      elevation: 2,
      highlightElevation: 4,
      extendedTextStyle: textTheme.labelLarge,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      labelStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      side: BorderSide(color: colorScheme.outlineVariant),
      backgroundColor: colorScheme.surfaceContainerLow,
      selectedColor: colorScheme.primary,
      secondarySelectedColor: colorScheme.primary,
      secondaryLabelStyle: textTheme.labelLarge?.copyWith(
        fontSize: 13,
        color: colorScheme.onPrimary,
      ),
      shape: const StadiumBorder(),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(0, 48),
        selectedBackgroundColor: colorScheme.primaryContainer,
        selectedForegroundColor: colorScheme.onPrimaryContainer,
        side: BorderSide(color: colorScheme.outlineVariant),
        textStyle: textTheme.labelLarge,
      ),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      selectedColor: colorScheme.primary,
      selectedTileColor: colorScheme.primaryContainer.withValues(alpha: 0.5),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colorScheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: textTheme.titleLarge,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark
          ? colorScheme.surfaceContainerHighest
          : const Color(0xff1f2433),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: dark ? colorScheme.onSurface : Colors.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: radius),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colorScheme.primary,
      linearTrackColor: colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(8),
    ),
    dividerTheme: DividerThemeData(
      color: colorScheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: dark
            ? colorScheme.surfaceContainerHighest
            : const Color(0xff1f2433),
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: textTheme.bodySmall?.copyWith(
        color: dark ? colorScheme.onSurface : Colors.white,
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: colorScheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      headerBackgroundColor: colorScheme.primary,
      headerForegroundColor: colorScheme.onPrimary,
    ),
  );
}
