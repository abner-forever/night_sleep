import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light, AppTokens.light);

  static ThemeData dark() => _build(Brightness.dark, AppTokens.dark);

  static ThemeData _build(Brightness brightness, AppTokens tokens) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final text = base.textTheme.merge(_textTheme(tokens));

    return base.copyWith(
      extensions: [tokens],
      scaffoldBackgroundColor: tokens.bgBase,
      canvasColor: tokens.bgBase,
      colorScheme: base.colorScheme.copyWith(
        brightness: brightness,
        primary: tokens.accent,
        onPrimary: brandActionInk,
        secondary: tokens.accentViolet,
        surface: tokens.bgCardSolid,
        onSurface: tokens.textPrimary,
        error: tokens.danger,
        onError: brightness == Brightness.dark ? tokens.bgBase : Colors.white,
        outline: tokens.border,
      ),
      textTheme: text,
      primaryTextTheme: text,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      // The prototype fades the top of the scroll content instead of drawing a
      // hard divider under the header.
      appBarTheme: AppBarTheme(
        toolbarHeight: kSubpageNavigationHeight + 2 * kSubpageToolbarPadding,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: tokens.textPrimary,
      ),
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 0.5,
        space: 0.5,
      ),
      // Dialogs are replaced by bottom sheets throughout, but a sane default
      // keeps any future dialog legible.
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.sheetBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sheet),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.sheetBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: tokens.accent,
        selectionColor: tokens.accentSoft,
        selectionHandleColor: tokens.accent,
      ),
    );
  }

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  // 睡眠时长、计时与评分使用等宽数字，中文沿用平台字体。
  static const sleepDigits = 'DINCond';

  static TextStyle num(
    BuildContext context, {
    double size = 14,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
    bool sleepMetric = false,
  }) {
    final tokens = AppTokens.of(context);
    final system = Theme.of(context).textTheme.bodyMedium;
    return TextStyle(
      fontFamily: sleepMetric ? sleepDigits : null,
      fontFamilyFallback: sleepMetric
          ? [
              if (system?.fontFamily case final family?) family,
              ...?system?.fontFamilyFallback,
            ]
          : null,
      fontSize: size,
      fontWeight: size >= 36 ? FontWeight.w500 : weight,
      color: color ?? tokens.textPrimary,
      letterSpacing: sleepMetric
          ? letterSpacing ?? size * .025
          : size >= 36
              ? -size * .025
              : letterSpacing ?? 0,
      fontFeatures: !sleepMetric && size >= 36
          ? const [FontFeature.proportionalFigures()]
          : tabular,
      height: size >= 36 ? 1.05 : 1.1,
    );
  }

  static TextTheme _textTheme(AppTokens tokens) {
    TextStyle t(
      double size,
      FontWeight weight, {
      double height = 1.3,
      Color? color,
    }) =>
        TextStyle(
          fontSize: size,
          fontWeight: weight,
          letterSpacing: 0,
          fontFeatures: tabular,
          height: height,
          color: color ?? tokens.textPrimary,
        );

    return TextTheme(
      displaySmall: t(34, FontWeight.w700, height: 1.2),
      headlineMedium: t(28, FontWeight.w600, height: 1.2),
      headlineSmall: t(20, FontWeight.w600),
      titleLarge: t(17, FontWeight.w600),
      titleMedium: t(15, FontWeight.w600),
      titleSmall: t(15, FontWeight.w600),
      bodyLarge: t(17, FontWeight.w400, height: 1.45),
      bodyMedium: t(15, FontWeight.w400, height: 1.45),
      bodySmall: t(12, FontWeight.w400, height: 1.4, color: tokens.textMuted),
      labelLarge: t(15, FontWeight.w600),
      labelMedium: t(12, FontWeight.w600),
      labelSmall: t(15, FontWeight.w600, color: tokens.textMuted),
    );
  }
}
