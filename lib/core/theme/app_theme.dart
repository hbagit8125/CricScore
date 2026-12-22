import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

/// Font families bundled in assets/fonts (SIL Open Font License).
abstract final class AppFonts {
  /// Body and interface text. Its figures all have the same width, so
  /// columns of numbers line up.
  static const body = 'HankenGrotesk';

  /// Round lettering for the score, bubbles and headings.
  static const display = 'Fredoka';
}

/// Corner radii. Things that are pressed are fully round instead.
abstract final class AppRadius {
  static const field = Radius.circular(20);
  static const panel = Radius.circular(28);
  static const sheet = Radius.circular(34);
}

abstract final class AppSpace {
  /// From the edge of the screen to panels, titles and loose content.
  static const page = 16.0;
}

abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light, Brightness.light);

  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData outdoor() => _build(AppColors.outdoor, Brightness.light);

  /// Dark clock and battery on light water, light ones on dark.
  static SystemUiOverlayStyle statusBar(Brightness brightness) =>
      (brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          );

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.foreground,
      onPrimary: c.surface,
      secondary: c.accent,
      onSecondary: c.onAccent,
      error: c.wicket,
      onError: c.onSemantic,
      surface: c.surface,
      onSurface: c.foreground,
      onSurfaceVariant: c.muted,
      outline: c.line,
      outlineVariant: c.line,
      surfaceContainerHighest: c.key,
      surfaceContainerHigh: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerLow: c.surface,
      secondaryContainer: c.selected,
      onSecondaryContainer: c.onSelected,
    );
    const control = StadiumBorder();
    final side = BorderSide(color: c.line, width: c.edge);
    const buttonText = TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: c.background,
      applyElevationOverlayColor: false,
      canvasColor: c.surface,
      splashFactory: InkRipple.splashFactory,
      extensions: [c],
    );
    TextStyle display(TextStyle? s, double size) => s!.copyWith(
      fontFamily: AppFonts.display,
      fontWeight: FontWeight.w600,
      fontSize: size,
      height: 1.15,
      letterSpacing: 0,
    );
    final t = base.textTheme;
    final field = OutlineInputBorder(
      borderRadius: const BorderRadius.all(AppRadius.field),
      borderSide: side,
    );

    return base.copyWith(
      textTheme: t
          .copyWith(
            displayLarge: display(t.displayLarge, 64),
            headlineMedium: display(t.headlineMedium, 30),
            headlineSmall: display(t.headlineSmall, 24),
            titleLarge: display(t.titleLarge, 20),
            titleMedium: t.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
            bodyMedium: t.bodyMedium?.copyWith(fontSize: 15, height: 1.4),
            bodySmall: t.bodySmall?.copyWith(fontSize: 13, height: 1.4),
          )
          .apply(bodyColor: c.foreground, displayColor: c.foreground),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        systemOverlayStyle: statusBar(brightness),
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        titleTextStyle: display(t.titleLarge, 22).copyWith(color: c.foreground),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.key,
          disabledForegroundColor: c.muted,
          minimumSize: const Size.fromHeight(56),
          shape: control,
          textStyle: buttonText.copyWith(fontSize: 17),
          backgroundBuilder: (context, states, child) => DecoratedBox(
            decoration: ShapeDecoration(
              shape: control,
              // Light on the upper half, as on wet glass.
              gradient: !c.glossy || states.contains(WidgetState.disabled)
                  ? null
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        for (final a in const [
                          0.2,
                          0.15,
                          0.09,
                          0.04,
                          0.01,
                          0.0,
                        ])
                          c.shine.withValues(alpha: a),
                      ],
                    ),
            ),
            child: child,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.foreground,
          backgroundColor: c.surface,
          minimumSize: const Size(64, 48),
          side: side,
          shape: control,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.foreground,
          minimumSize: const Size(48, 48),
          shape: control,
          textStyle: buttonText.copyWith(fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        labelStyle: TextStyle(color: c.muted),
        hintStyle: TextStyle(color: c.muted),
        border: field,
        enabledBorder: field,
        focusedBorder: field.copyWith(
          borderSide: BorderSide(color: c.foreground, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.selected,
        side: side,
        shape: control,
        showCheckmark: false,
        labelStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15,
          color: c.foreground,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15,
          color: c.onSelected,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.selected : c.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.selected) ? c.onSelected : c.foreground,
          ),
          side: WidgetStatePropertyAll(side),
          shape: const WidgetStatePropertyAll(control),
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 8),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.onSelected,
        unselectedLabelColor: c.muted,
        splashBorderRadius: const BorderRadius.all(Radius.circular(24)),
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: ShapeDecoration(color: c.selected, shape: control),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: display(
          t.headlineSmall,
          26,
        ).copyWith(color: c.foreground),
        contentTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15,
          height: 1.4,
          color: c.foreground,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(AppRadius.sheet),
          side: side,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(AppRadius.field),
          side: side,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.selected,
        contentTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15,
          color: c.onSelected,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(AppRadius.field),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.selected : c.key,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onSelected : c.muted,
        ),
        trackOutlineColor: WidgetStatePropertyAll(c.muted),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.muted,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: c.foreground,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          color: c.muted,
        ),
        leadingAndTrailingTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
      ),
      dividerTheme: DividerThemeData(color: c.line, space: 1, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.onAccent),
    );
  }
}
