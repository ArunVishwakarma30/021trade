import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_page_transitions.dart';

/// Dark theme for the whole app.
///
/// Inter is bundled (no runtime font fetch, so no first-frame font swap) and
/// tabular figures are on everywhere, so live prices never shift width as
/// digits change.
abstract final class AppTheme {
  static const String fontFamily = 'Inter';
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];
  static const double radius = 16;

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.teal,
      onPrimary: Color(0xFF032420),
      primaryContainer: Color(0xFF0F3B39),
      onPrimaryContainer: AppColors.teal,
      secondary: AppColors.indigo,
      onSecondary: Color(0xFF0E1033),
      secondaryContainer: Color(0xFF262A5C),
      onSecondaryContainer: Color(0xFFD9DCFF),
      error: AppColors.loss,
      onError: Color(0xFF3B0A14),
      errorContainer: Color(0xFF4A1726),
      onErrorContainer: Color(0xFFFFD9DF),
      surface: AppColors.background,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textMuted,
      surfaceContainerLowest: AppColors.background,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceHigh,
      surfaceContainerHighest: AppColors.surfaceHighest,
      outline: AppColors.outline,
      outlineVariant: AppColors.outline,
      inverseSurface: AppColors.text,
      onInverseSurface: AppColors.background,
      shadow: Colors.black,
      scrim: Colors.black,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      brightness: Brightness.dark,
    );
    final text = _textTheme(base.textTheme);
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: text,
      extensions: const [MarketColors.dark],
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // Keep the native swipe-back gesture on Apple platforms.
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.linux: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.windows: FadeSlidePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.background,
        ),
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        iconTheme: const IconThemeData(color: AppColors.text),
        actionsIconTheme: const IconThemeData(color: AppColors.textMuted),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: AppColors.outline),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.textMuted,
        textColor: AppColors.text,
        shape: rounded,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodySmall,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outline,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: AppColors.textMuted),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.teal,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        extendedTextStyle: text.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: text.labelLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          disabledBackgroundColor: AppColors.surfaceHighest,
          disabledForegroundColor: AppColors.textMuted,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.teal,
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.textMuted),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textMuted,
          side: const BorderSide(color: AppColors.outline),
          minimumSize: const Size(0, 48),
          textStyle: text.labelLarge?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: text.bodyMedium?.copyWith(color: AppColors.textMuted),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: AppColors.teal),
        prefixIconColor: AppColors.textMuted,
        border: _inputBorder(AppColors.outline),
        enabledBorder: _inputBorder(AppColors.outline),
        focusedBorder: _inputBorder(AppColors.teal, width: 1.6),
        errorBorder: _inputBorder(AppColors.loss),
        focusedErrorBorder: _inputBorder(AppColors.loss, width: 1.6),
        errorStyle: text.bodySmall?.copyWith(
          color: AppColors.loss,
          fontWeight: FontWeight.w500,
        ),
        errorMaxLines: 3,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        contentTextStyle: text.bodyMedium,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surfaceHigh,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.outline),
        ),
        textStyle: text.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceHighest,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.text),
        actionTextColor: AppColors.teal,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.teal,
        circularTrackColor: AppColors.surfaceHigh,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.surfaceHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: text.bodySmall?.copyWith(color: AppColors.text),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.teal,
        selectionHandleColor: AppColors.teal,
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  static TextTheme _textTheme(TextTheme base) {
    TextStyle? t(TextStyle? s, {FontWeight? w, double? ls}) => s?.copyWith(
      fontFamily: fontFamily,
      fontWeight: w,
      letterSpacing: ls,
      fontFeatures: _tabular,
    );
    return base
        .copyWith(
          displaySmall: t(base.displaySmall, w: FontWeight.w700, ls: -0.8),
          headlineMedium: t(base.headlineMedium, w: FontWeight.w700, ls: -0.6),
          headlineSmall: t(base.headlineSmall, w: FontWeight.w700, ls: -0.4),
          titleLarge: t(base.titleLarge, w: FontWeight.w700, ls: -0.2),
          titleMedium: t(base.titleMedium, w: FontWeight.w600, ls: -0.1),
          titleSmall: t(base.titleSmall, w: FontWeight.w600),
          bodyLarge: t(base.bodyLarge, w: FontWeight.w400),
          bodyMedium: t(base.bodyMedium, w: FontWeight.w400),
          bodySmall: t(base.bodySmall, w: FontWeight.w500),
          labelLarge: t(base.labelLarge, w: FontWeight.w600),
          labelMedium: t(base.labelMedium, w: FontWeight.w600, ls: 0.3),
          labelSmall: t(base.labelSmall, w: FontWeight.w600, ls: 0.6),
        )
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text);
  }
}
