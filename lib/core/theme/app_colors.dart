import 'package:flutter/material.dart';

/// Colour tokens for every theme.
///
/// Everything neutral is a tint of one navy, taken from the painted boards
/// of a hand-worked scoreboard. Yellow is the paint on those boards and the
/// colour of the main action. Runs, wickets and extras keep their own
/// colours in every theme and always come with a word or a symbol.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.key,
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
    required this.board,
    required this.plate,
    required this.onBoard,
    required this.boardMuted,
    required this.boardLine,
    required this.boardRuns,
    required this.boardWicket,
    required this.boardExtras,
    this.edge = 1,
  });

  static const light = AppColors(
    background: Color(0xFFEDF0F7),
    surface: Color(0xFFFFFFFF),
    key: Color(0xFFE1E6F1),
    foreground: Color(0xFF14203B),
    muted: Color(0xFF4C5975),
    line: Color(0xFFCBD3E4),
    runs: Color(0xFF17744A),
    wicket: Color(0xFFBC2433),
    extras: Color(0xFF2A57BF),
    onSemantic: Color(0xFFFFFFFF),
    accent: Color(0xFFFFC83D),
    onAccent: Color(0xFF14203B),
    selected: Color(0xFF15224A),
    onSelected: Color(0xFFFFFFFF),
    board: Color(0xFF15224A),
    plate: Color(0xFF0A122C),
    onBoard: Color(0xFFF4F6FC),
    boardMuted: Color(0xFFAEBBDD),
    boardLine: Color(0xFF31416F),
    boardRuns: Color(0xFF4CC587),
    boardWicket: Color(0xFFFF7A7F),
    boardExtras: Color(0xFF8DB1FF),
  );

  static const dark = AppColors(
    background: Color(0xFF0C1326),
    surface: Color(0xFF151F39),
    key: Color(0xFF212D4D),
    foreground: Color(0xFFEEF2FB),
    muted: Color(0xFFA6B2CF),
    line: Color(0xFF2B3859),
    runs: Color(0xFF4CC587),
    wicket: Color(0xFFFF7A7F),
    extras: Color(0xFF8DB1FF),
    onSemantic: Color(0xFF0C1326),
    accent: Color(0xFFFFC83D),
    onAccent: Color(0xFF14203B),
    selected: Color(0xFFEEF2FB),
    onSelected: Color(0xFF14203B),
    board: Color(0xFF1A2750),
    plate: Color(0xFF090F22),
    onBoard: Color(0xFFF4F6FC),
    boardMuted: Color(0xFFAEBBDD),
    boardLine: Color(0xFF35457A),
    boardRuns: Color(0xFF4CC587),
    boardWicket: Color(0xFFFF7A7F),
    boardExtras: Color(0xFF8DB1FF),
  );

  /// For bright sunshine: black on white, black edges, deeper colours.
  static const outdoor = AppColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    key: Color(0xFFE6E9F0),
    foreground: Color(0xFF000000),
    muted: Color(0xFF262C3A),
    line: Color(0xFF000000),
    runs: Color(0xFF005A30),
    wicket: Color(0xFFA30018),
    extras: Color(0xFF0B3A9E),
    onSemantic: Color(0xFFFFFFFF),
    accent: Color(0xFFFFC400),
    onAccent: Color(0xFF000000),
    selected: Color(0xFF000000),
    onSelected: Color(0xFFFFFFFF),
    board: Color(0xFF000000),
    plate: Color(0xFF000000),
    onBoard: Color(0xFFFFFFFF),
    boardMuted: Color(0xFFE3E8F4),
    boardLine: Color(0xFF8C96AE),
    boardRuns: Color(0xFF6BE3A4),
    boardWicket: Color(0xFFFF9A9E),
    boardExtras: Color(0xFFA9C4FF),
    edge: 1.5,
  );

  /// The page behind everything.
  final Color background;

  /// Rows, sheets and the keypad tray.
  final Color surface;

  /// Fill for keypad keys, chips and fields.
  final Color key;
  final Color foreground;
  final Color muted;
  final Color line;
  final Color runs;
  final Color wicket;
  final Color extras;

  /// Text drawn on top of [runs], [wicket] or [extras].
  final Color onSemantic;

  /// The main action on a screen.
  final Color accent;
  final Color onAccent;

  /// A chosen chip or segment.
  final Color selected;
  final Color onSelected;

  /// The scoreboard: dark in every theme, like the real thing.
  final Color board;

  /// The number plates hung on the board.
  final Color plate;
  final Color onBoard;
  final Color boardMuted;
  final Color boardLine;
  final Color boardRuns;
  final Color boardWicket;
  final Color boardExtras;

  /// Width of borders; thicker outdoors.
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
      surface: c((x) => x.surface),
      key: c((x) => x.key),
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
      board: c((x) => x.board),
      plate: c((x) => x.plate),
      onBoard: c((x) => x.onBoard),
      boardMuted: c((x) => x.boardMuted),
      boardLine: c((x) => x.boardLine),
      boardRuns: c((x) => x.boardRuns),
      boardWicket: c((x) => x.boardWicket),
      boardExtras: c((x) => x.boardExtras),
      edge: edge + (other.edge - edge) * t,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
