import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// A score on painted number plates, as hung on a ground's scoreboard:
/// runs in yellow, wickets in white. A plate turns over when its number
/// changes; the others stay still.
class ScorePlates extends StatelessWidget {
  const ScorePlates({
    super.key,
    required this.runs,
    required this.wickets,
    this.height = 76,
  });

  final int runs;
  final int wickets;
  final double height;

  /// "142/6", as people say it.
  String get score => '$runs/$wickets';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    List<Widget> plates(int value, Color ink, String part) {
      final digits = '$value'.split('');
      return [
        for (var i = 0; i < digits.length; i++)
          Padding(
            // Counted from the right, so units stay units at 99 to 100.
            key: ValueKey('$part-${digits.length - i}'),
            padding: EdgeInsets.only(left: i == 0 ? 0 : height * 0.05),
            child: _Plate(digit: digits[i], ink: ink, height: height),
          ),
      ];
    }

    return Semantics(
      label: '$runs for $wickets',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...plates(runs, colors.accent, 'runs'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: height * 0.12),
              child: Transform.rotate(
                angle: 0.28,
                child: Container(
                  width: height * 0.055,
                  height: height * 0.62,
                  color: colors.boardMuted,
                ),
              ),
            ),
            ...plates(wickets, colors.onBoard, 'wickets'),
          ],
        ),
      ),
    );
  }
}

class _Plate extends StatefulWidget {
  const _Plate({required this.digit, required this.ink, required this.height});

  final String digit;
  final Color ink;
  final double height;

  @override
  State<_Plate> createState() => _PlateState();
}

class _PlateState extends State<_Plate> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  late String _from = widget.digit;

  @override
  void didUpdateWidget(_Plate old) {
    super.didUpdateWidget(old);
    if (old.digit != widget.digit) {
      _from = old.digit;
      if (MediaQuery.disableAnimationsOf(context)) {
        _turn.value = 1;
      } else {
        _turn.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _turn,
    builder: (context, _) {
      final t = Curves.easeInOutCubic.transform(_turn.value);
      final firstHalf = t < 0.5;
      // The old number turns away, then the new one turns to face you.
      final angle = firstHalf ? t * math.pi : (t - 1) * math.pi;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.002)
          ..rotateX(angle),
        child: _face(context, firstHalf ? _from : widget.digit),
      );
    },
  );

  Widget _face(BuildContext context, String digit) {
    final h = widget.height;
    return CustomPaint(
      painter: _PlatePainter(context.colors.plate, context.colors.board),
      child: SizedBox(
        width: h * 0.66,
        height: h,
        child: Center(
          child: Text(
            digit,
            // The plates grow with the screen, not with text size.
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontWeight: FontWeight.w800,
              fontSize: h * 0.9,
              height: 1,
              color: widget.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// A plate with the two holes it hangs by.
class _PlatePainter extends CustomPainter {
  _PlatePainter(this.fill, this.hole);

  final Color fill;
  final Color hole;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, AppRadius.plate),
      Paint()..color = fill,
    );
    final r = size.height * 0.025;
    for (final x in [size.width * 0.16, size.width * 0.84]) {
      canvas.drawCircle(
        Offset(x, size.height * 0.08),
        r,
        Paint()..color = hole,
      );
    }
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.fill != fill || old.hole != hole;
}

/// The name of the app beside its mark: two hung plates showing a four and
/// a six.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 34, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppMark(size: size),
      SizedBox(width: size * 0.3),
      Flexible(
        child: Text(
          'CricScore',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: size,
            height: 1,
            color: color ?? context.colors.onBoard,
          ),
        ),
      ),
    ],
  );
}

class AppMark extends StatelessWidget {
  const AppMark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Plate(digit: '4', ink: colors.accent, height: size),
          SizedBox(width: size * 0.06),
          _Plate(digit: '6', ink: colors.onBoard, height: size),
        ],
      ),
    );
  }
}
