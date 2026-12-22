import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// A score on glass tiles: runs in blue, wickets in ink. A tile turns over
/// when its number changes; the others stay still.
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
              padding: EdgeInsets.symmetric(horizontal: height * 0.13),
              child: Transform.rotate(
                angle: 0.28,
                child: Container(
                  width: height * 0.06,
                  height: height * 0.56,
                  decoration: ShapeDecoration(
                    color: colors.muted,
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ),
            ...plates(wickets, colors.foreground, 'wickets'),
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
      painter: _TilePainter(context.colors),
      child: SizedBox(
        width: h * 0.7,
        height: h,
        child: Center(
          child: Text(
            digit,
            // The plates grow with the screen, not with text size.
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontWeight: FontWeight.w600,
              fontSize: h * 0.82,
              height: 1,
              color: widget.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// A rounded glass tile with light along its top.
class _TilePainter extends CustomPainter {
  _TilePainter(this.colors);

  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      box,
      Radius.circular(size.height * 0.24),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors.glossy
              ? [
                  Color.lerp(colors.surface, colors.shine, 0.12)!,
                  colors.surface,
                  colors.key,
                ]
              : [colors.surface, colors.surface],
        ).createShader(box),
    );
    canvas.drawRRect(
      shape.deflate(0.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = colors.line,
    );
  }

  @override
  bool shouldRepaint(_TilePainter old) => old.colors != colors;
}

/// The name of the app beside its mark: a four and a six as bubbles.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppMark(size: size * 1.15),
      SizedBox(width: size * 0.3),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'CricScore',
            maxLines: 1,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontSize: size, height: 1.1),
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
    Widget bubble(String digit, Color color, double size) => CustomPaint(
      painter: BubblePainter(
        color: color,
        colors: colors,
        tinted: true,
        shadow: false,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Text(
            digit,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontWeight: FontWeight.w600,
              fontSize: size * 0.62,
              height: 1,
              color: colors.onAccent,
            ),
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: size * 1.36,
        height: size,
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              child: bubble('6', colors.runs, size * 0.66),
            ),
            Positioned(
              left: 0,
              bottom: 0,
              child: bubble('4', colors.accent, size * 0.82),
            ),
          ],
        ),
      ),
    );
  }
}
