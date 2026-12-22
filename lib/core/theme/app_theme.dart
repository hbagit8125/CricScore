import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Font families bundled in assets/fonts (SIL Open Font License).
abstract final class AppFonts {
  /// Body and interface text. Its figures all have the same width, so
  /// columns of numbers line up.
  static const body = 'HankenGrotesk';

  /// Painted-sign lettering for the scoreboard, keys and headings.
  static const display = 'BigShoulders';
}

/// Corner radii: small on things that are pressed, larger on sheets.
abstract final class AppRadius {
  static const plate = Radius.circular(4);
  static const control = Radius.circular(10);
  static const sheet = Radius.circular(18);
}

abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light, Brightness.light);

  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData outdoor() => _build(AppColors.outdoor, Brightness.light);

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
    const control = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(AppRadius.control),
    );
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
      canvasColor: c.surface,
      splashFactory: InkRipple.splashFactory,
      extensions: [c],
    );
    TextStyle display(TextStyle? s, double size) => s!.copyWith(
      fontFamily: AppFonts.display,
      fontWeight: FontWeight.w800,
      fontSize: size,
      height: 1.1,
      letterSpacing: 0,
    );
    final t = base.textTheme;
    final field = OutlineInputBorder(
      borderRadius: const BorderRadius.all(AppRadius.control),
      borderSide: side,
    );

    return base.copyWith(
      textTheme: t
          .copyWith(
            displayLarge: display(t.displayLarge, 64),
            headlineMedium: display(t.headlineMedium, 34),
            headlineSmall: display(t.headlineSmall, 27),
            titleLarge: display(t.titleLarge, 22),
            titleMedium: t.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
            bodyMedium: t.bodyMedium?.copyWith(fontSize: 15, height: 1.4),
            bodySmall: t.bodySmall?.copyWith(fontSize: 13, height: 1.4),
          )
          .apply(bodyColor: c.foreground, displayColor: c.foreground),
      appBarTheme: AppBarTheme(
        backgroundColor: c.board,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.onBoard,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        titleTextStyle: display(t.titleLarge, 24).copyWith(color: c.onBoard),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.key,
          disabledForegroundColor: c.muted,
          minimumSize: const Size.fromHeight(54),
          shape: control,
          textStyle: buttonText.copyWith(fontSize: 17),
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
        labelColor: c.onBoard,
        unselectedLabelColor: c.boardMuted,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.label,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: c.accent, width: 4),
        ),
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
          borderRadius: const BorderRadius.all(AppRadius.control),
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
        shape: control,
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      dividerTheme: DividerThemeData(color: c.line, space: 1, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.onAccent),
    );
  }
}
