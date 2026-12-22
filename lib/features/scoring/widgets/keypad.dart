import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/glass.dart';
import '../scoring_logic.dart';

/// The scoring keypad. Always on screen; one tap records an ordinary ball.
///
/// Extras arm first: Wide, No ball, Byes or Leg byes light up, and the next
/// runs key records the extra with those runs. Tapping the lit key again
/// disarms it.
class Keypad extends StatelessWidget {
  const Keypad({
    super.key,
    required this.armed,
    required this.position,
    required this.onRuns,
    required this.onExtra,
    required this.onWicket,
    required this.onUndo,
    required this.onMore,
    required this.canUndo,
    this.undoLabel = 'Undo',
    this.leftHanded = false,
    this.compact = false,
  });

  final ArmedExtra armed;

  /// The ball about to be bowled, e.g. "Over 4, ball 3".
  final String position;
  final ValueChanged<int> onRuns;
  final ValueChanged<ArmedExtra> onExtra;
  final VoidCallback onWicket;
  final VoidCallback onUndo;
  final VoidCallback onMore;
  final bool canUndo;

  /// Says what will be undone, e.g. "Undo 4".
  final String undoLabel;

  /// Wicket and undo on the left, for scoring with the left thumb.
  final bool leftHanded;

  /// Shorter keys, for small screens.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tall = compact ? 48.0 : 64.0;
    const low = 48.0;
    Widget runs(int n) => _Key(
      key: Key('runs$n'),
      label: '$n',
      semantics: _runsSemantics(n),
      height: tall,
      numeral: true,
      onTap: (n == 6 && !armed.allowsSix) || (n == 0 && !armed.allowsZero)
          ? null
          : () => onRuns(n),
      fill: n == 4 || n == 6 ? colors.runs : null,
      ink: n == 4 || n == 6 ? colors.onSemantic : null,
    );
    Widget extra(String label, ArmedExtra e) {
      final lit = switch (e) {
        ArmedExtra.byes =>
          armed == ArmedExtra.byes || armed == ArmedExtra.noBallByes,
        ArmedExtra.legByes =>
          armed == ArmedExtra.legByes || armed == ArmedExtra.noBallLegByes,
        ArmedExtra.noBall =>
          armed == ArmedExtra.noBall ||
              armed == ArmedExtra.noBallByes ||
              armed == ArmedExtra.noBallLegByes,
        _ => armed == e,
      };
      return _Key(
        key: Key('extra-${e.name}'),
        label: label,
        semantics: label,
        selected: lit,
        height: low,
        onTap: () => onExtra(e),
        fill: lit ? colors.extras : null,
        ink: lit ? colors.onSemantic : colors.extras,
      );
    }

    final wicket = _Key(
      key: const Key('wicket'),
      label: 'Wicket',
      semantics: 'Wicket',
      height: tall,
      large: true,
      onTap: onWicket,
      fill: colors.wicket,
      ink: colors.onSemantic,
    );
    final undo = _Key(
      key: const Key('undo'),
      label: undoLabel,
      semantics: undoLabel,
      height: low,
      icon: Icons.undo_rounded,
      onTap: canUndo ? onUndo : null,
    );
    final more = _Key(
      key: const Key('more'),
      label: 'More',
      semantics: 'More actions',
      height: low,
      icon: Icons.more_horiz_rounded,
      onTap: onMore,
    );
    final arming = armed != ArmedExtra.none;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Always one line, so the keys never move under the thumb.
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            arming ? _armedHint(armed) : position,
            key: Key(arming ? 'armedHint' : 'nextBall'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              color: arming ? colors.extras : colors.muted,
              fontWeight: arming ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        _Row([(1, runs(0)), (1, runs(1)), (1, runs(2)), (1, runs(3))]),
        _Row(
          leftHanded
              ? [(2, wicket), (1, runs(4)), (1, runs(6))]
              : [(1, runs(4)), (1, runs(6)), (2, wicket)],
        ),
        _Row([
          (1, extra('Wide', ArmedExtra.wide)),
          (1, extra('No ball', ArmedExtra.noBall)),
          (1, extra('Byes', ArmedExtra.byes)),
          (1, extra('Leg byes', ArmedExtra.legByes)),
        ]),
        // Undo is on the thumb's side, a row away from Wicket.
        _Row(
          leftHanded ? [(1, undo), (1, more)] : [(1, more), (1, undo)],
          last: true,
        ),
      ],
    );
  }

  String _runsSemantics(int n) {
    final run = n == 1 ? 'run' : 'runs';
    return switch (armed) {
      ArmedExtra.none =>
        n == 0
            ? 'Dot ball'
            : n == 4 || n == 6
            ? '$n, boundary'
            : '$n $run',
      ArmedExtra.wide =>
        n == 4
            ? 'Wide to the boundary'
            : n == 0
            ? 'Wide, no runs taken'
            : 'Wide and $n $run',
      ArmedExtra.noBall => 'No-ball and $n off the bat',
      ArmedExtra.byes => n == 1 ? '1 bye' : '$n byes',
      ArmedExtra.legByes => n == 1 ? '1 leg bye' : '$n leg byes',
      ArmedExtra.noBallByes => 'No-ball and $n ${n == 1 ? 'bye' : 'byes'}',
      ArmedExtra.noBallLegByes =>
        'No-ball and $n ${n == 1 ? 'leg bye' : 'leg byes'}',
    };
  }

  static String _armedHint(ArmedExtra e) => switch (e) {
    ArmedExtra.wide => 'Wide: now tap the runs they ran, or 0',
    ArmedExtra.noBall => 'No ball: now tap the runs off the bat, or 0',
    ArmedExtra.byes => 'Byes: now tap how many',
    ArmedExtra.legByes => 'Leg byes: now tap how many',
    ArmedExtra.noBallByes => 'No ball and byes: now tap how many byes',
    ArmedExtra.noBallLegByes => 'No ball and leg byes: now tap how many',
    ArmedExtra.none => '',
  };
}

class _Row extends StatelessWidget {
  const _Row(this.keys, {this.last = false});

  final List<(int flex, Widget key)> keys;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 8),
    child: Row(
      children: [
        for (final (i, (flex, key)) in keys.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(flex: flex, child: key),
        ],
      ],
    ),
  );
}

/// One key, as a bubble: round for runs, long for the rest. It sinks a
/// little under the thumb, and a ring runs out from it when a runs key is
/// let go.
class _Key extends StatefulWidget {
  const _Key({
    super.key,
    required this.label,
    required this.semantics,
    required this.onTap,
    required this.height,
    this.fill,
    this.ink,
    this.icon,
    this.numeral = false,
    this.large = false,
    this.selected,
  });

  final String label;
  final String semantics;
  final VoidCallback? onTap;
  final double height;
  final Color? fill;
  final Color? ink;
  final IconData? icon;
  final bool numeral;
  final bool large;
  final bool? selected;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> with SingleTickerProviderStateMixin {
  var _down = false;
  late final _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  void _press(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  void _tap() {
    if (widget.numeral && !MediaQuery.disableAnimationsOf(context)) {
      _ring.forward(from: 0);
    }
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = widget.onTap != null;
    final ink = enabled ? widget.ink ?? colors.foreground : colors.muted;
    final display = widget.numeral || widget.large;
    final text = Text(
      widget.label,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontFamily: display ? AppFonts.display : AppFonts.body,
        fontSize: widget.numeral
            ? 30
            : widget.large
            ? 24
            : 15,
        height: 1.1,
        fontWeight: display ? FontWeight.w600 : FontWeight.w700,
        color: ink,
      ),
    );
    final tint = widget.ink ?? colors.accent;
    return Semantics(
      button: true,
      label: widget.semantics,
      selected: widget.selected,
      enabled: enabled,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Center(
        heightFactor: 1,
        child: SizedBox(
          width: widget.numeral ? widget.height : double.infinity,
          height: widget.height,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              if (widget.numeral)
                ScaleTransition(
                  scale: Tween(begin: 0.9, end: 1.3).animate(
                    CurvedAnimation(parent: _ring, curve: Curves.easeOut),
                  ),
                  child: FadeTransition(
                    opacity: TweenSequence([
                      TweenSequenceItem(
                        tween: Tween(begin: 0.0, end: 0.7),
                        weight: 1,
                      ),
                      TweenSequenceItem(
                        tween: Tween(begin: 0.7, end: 0.0),
                        weight: 5,
                      ),
                    ]).animate(_ring),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.fill ?? tint,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              AnimatedScale(
                scale: _down ? 0.92 : 1,
                duration: const Duration(milliseconds: 90),
                child: Opacity(
                  opacity: enabled || !colors.glossy ? 1 : 0.65,
                  child: CustomPaint(
                    painter: BubblePainter(
                      color: enabled
                          ? widget.fill ?? colors.key
                          : colors.surface,
                      colors: colors,
                      tinted: enabled && widget.fill != null,
                      shadow: enabled,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: enabled ? _tap : null,
                        onHighlightChanged: enabled ? _press : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          child: Center(
                            // Labels stay on one line, whatever the text size.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: widget.icon == null
                                  ? text
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(widget.icon, size: 20, color: ink),
                                        const SizedBox(width: 6),
                                        text,
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
