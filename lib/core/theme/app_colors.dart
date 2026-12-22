import 'package:flutter/material.dart';

/// Colour tokens for every theme.
///
/// The app is glass over water: everything neutral is a tint of one blue.
/// Runs, wickets and extras keep their own colours in every theme and always
/// come with a word or a symbol.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.shallows,
    required this.surface,
    required this.key,
    required this.water,
    required this.foreground,
    required this.muted,
    required this.line,
    required this.runs,
    required this.wicket,
    required this.extras,
    required this.onSemantic,
    required this.accent,
    required this.onAccent,
    required this.selected,
    required this.onSelected,
    required this.glassTop,
    required this.glassBottom,
    required this.rim,
    required this.shine,
    required this.shadow,
    this.glossy = true,
    this.sunlight = 1,
    this.edge = 1.5,
  });

  static const light = AppColors(
    background: Color(0xFFC4E4F8),
    shallows: Color(0xFFEDF8FF),
    surface: Color(0xFFF6FBFF),
    key: Color(0xFFDCEFFB),
    water: Color(0xFFC9E7F9),
    foreground: Color(0xFF0B2F4A),
    muted: Color(0xFF3A5A72),
    line: Color(0xFF9CC6E0),
    runs: Color(0xFF0B6E55),
    wicket: Color(0xFFB8233F),
    extras: Color(0xFF125AA8),
    onSemantic: Color(0xFFFFFFFF),
    accent: Color(0xFF0B63AE),
    onAccent: Color(0xFFFFFFFF),
    selected: Color(0xFF0B63AE),
    onSelected: Color(0xFFFFFFFF),
    glassTop: Color(0xE6FFFFFF),
    glassBottom: Color(0x8CFFFFFF),
    rim: Color(0xF2FFFFFF),
    shine: Color(0xFFFFFFFF),
    shadow: Color(0x2E1B6A9E),
  );

  /// The same water at night.
  static const dark = AppColors(
    background: Color(0xFF072338),
    shallows: Color(0xFF0D3A59),
    surface: Color(0xFF12405F),
    key: Color(0xFF194665),
    water: Color(0xFF14496D),
    foreground: Color(0xFFEFF8FF),
    muted: Color(0xFFB4D2E6),
    line: Color(0xFF2F6384),
    runs: Color(0xFF5ED9AC),
    wicket: Color(0xFFFF9AA6),
    extras: Color(0xFF9CCBFF),
    onSemantic: Color(0xFF06253C),
    accent: Color(0xFF7CCBFF),
    onAccent: Color(0xFF06253C),
    selected: Color(0xFF7CCBFF),
    onSelected: Color(0xFF06253C),
    glassTop: Color(0x38BFE4FF),
    glassBottom: Color(0x14BFE4FF),
    rim: Color(0x4DCDEBFF),
    shine: Color(0xFFE3F5FF),
    shadow: Color(0x66021421),
    sunlight: 0.2,
  );

  /// For bright sunshine: black on white, black edges, nothing see-through.
  static const outdoor = AppColors(
    background: Color(0xFFFFFFFF),
    shallows: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    key: Color(0xFFE4EEF5),
    water: Color(0xFFFFFFFF),
    foreground: Color(0xFF000000),
    muted: Color(0xFF1F3242),
    line: Color(0xFF000000),
    runs: Color(0xFF005A30),
    wicket: Color(0xFFA30018),
    extras: Color(0xFF0B3A9E),
    onSemantic: Color(0xFFFFFFFF),
    accent: Color(0xFF0B3A9E),
    onAccent: Color(0xFFFFFFFF),
    selected: Color(0xFF000000),
    onSelected: Color(0xFFFFFFFF),
    glassTop: Color(0xFFFFFFFF),
    glassBottom: Color(0xFFFFFFFF),
    rim: Color(0xFF000000),
    shine: Color(0xFFFFFFFF),
    shadow: Color(0x00000000),
    glossy: false,
  );

  /// The deep end: the top of the page.
  final Color background;

  /// The foot of the page.
  final Color shallows;

  /// Glass as it looks over the page; solid, for menus and fields.
  final Color surface;

  /// Bubbles, chips and chosen rows.
  final Color key;

  /// The water rising inside the scoreboard.
  final Color water;
  final Color foreground;
  final Color muted;
  final Color line;
  final Color runs;
  final Color wicket;
  final Color extras;

  /// Text drawn on top of [runs], [wicket] or [extras].
  final Color onSemantic;

  /// The main action on a screen, and the number that matters most.
  final Color accent;
  final Color onAccent;

  /// A chosen chip, tab or segment.
  final Color selected;
  final Color onSelected;

  /// The sheen across a panel, from its top left to its bottom right.
  final Color glassTop;
  final Color glassBottom;

  /// The bright edge of a panel.
  final Color rim;

  /// Reflections on bubbles and glass.
  final Color shine;

  /// A tint of the water, never grey.
  final Color shadow;

  /// Whether glass and bubbles catch the light. Off outdoors, where
  /// reflections only make things harder to read.
  final bool glossy;

  /// How strongly light falls on the water, from 0 to 1. Less at night, so
  /// text stays easy to read.
  final double sunlight;

  /// Width of panel edges.
  final double edge;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color c(Color Function(AppColors) of) =>
        Color.lerp(of(this), of(other), t)!;
    return AppColors(
      background: c((x) => x.background),
      shallows: c((x) => x.shallows),
      surface: c((x) => x.surface),
      key: c((x) => x.key),
      water: c((x) => x.water),
      foreground: c((x) => x.foreground),
      muted: c((x) => x.muted),
      line: c((x) => x.line),
      runs: c((x) => x.runs),
      wicket: c((x) => x.wicket),
      extras: c((x) => x.extras),
      onSemantic: c((x) => x.onSemantic),
      accent: c((x) => x.accent),
      onAccent: c((x) => x.onAccent),
      selected: c((x) => x.selected),
      onSelected: c((x) => x.onSelected),
      glassTop: c((x) => x.glassTop),
      glassBottom: c((x) => x.glassBottom),
      rim: c((x) => x.rim),
      shine: c((x) => x.shine),
      shadow: c((x) => x.shadow),
      glossy: t < 0.5 ? glossy : other.glossy,
      sunlight: sunlight + (other.sunlight - sunlight) * t,
      edge: edge + (other.edge - edge) * t,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
