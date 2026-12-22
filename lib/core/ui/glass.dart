import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// A page: water behind, content on glass in front.
///
/// [dock] floats over the foot of the page and the content scrolls under it.
class WaterScaffold extends StatelessWidget {
  const WaterScaffold({super.key, required this.body, this.appBar, this.dock});

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? dock;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Painted once and kept, so scrolling and typing cost nothing here.
        RepaintBoundary(child: CustomPaint(painter: _WaterPainter(colors))),
        Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: dock != null,
          appBar: appBar,
          body: body,
          bottomNavigationBar: dock,
        ),
      ],
    );
  }
}

class _WaterPainter extends CustomPainter {
  _WaterPainter(this.colors);

  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final top = colors.background;
    final bottom = colors.shallows;
    canvas.drawRect(
      all,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          // Eased, so no band shows where the fade ends.
          [for (final t in _ease) Color.lerp(top, bottom, t)!],
          const [0, 0.15, 0.3, 0.45, 0.6, 0.8, 1],
        ),
    );
    if (!colors.glossy) return;
    // Light falling through the surface.
    void glow(Offset at, double radius, double strength) {
      canvas.drawCircle(
        at,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(
            at,
            radius,
            [
              for (final a in const [1.0, 0.75, 0.45, 0.2, 0.06, 0.0])
                colors.shine.withValues(alpha: strength * a),
            ],
            const [0, 0.2, 0.42, 0.65, 0.85, 1],
          ),
      );
    }

    final w = size.shortestSide;
    glow(
      Offset(size.width * 0.9, size.height * 0.06),
      w * 0.75,
      0.55 * colors.sunlight,
    );
    glow(
      Offset(size.width * 0.02, size.height * 0.62),
      w * 0.65,
      0.4 * colors.sunlight,
    );
    // A few bubbles on their way up.
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = colors.shine.withValues(alpha: 0.6 * colors.sunlight);
    for (final (x, y, r) in const [
      (0.93, 0.42, 0.05),
      (0.84, 0.47, 0.022),
      (0.06, 0.86, 0.06),
      (0.16, 0.8, 0.02),
      (0.95, 0.9, 0.03),
    ]) {
      canvas.drawCircle(Offset(size.width * x, size.height * y), w * r, rim);
    }
  }

  static const _ease = [0.0, 0.06, 0.2, 0.42, 0.65, 0.9, 1.0];

  @override
  bool shouldRepaint(_WaterPainter old) => old.colors != colors;
}

/// A rounded sheet of glass.
///
/// The glass is drawn, not blurred, because blurring what is behind every
/// panel stutters on cheaper phones. [blur] is for the few that content
/// scrolls under.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.symmetric(horizontal: AppSpace.page),
    this.padding = EdgeInsets.zero,
    this.radius = AppRadius.panel,
    this.blur = false,
  });

  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final Radius radius;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shape = BorderRadius.all(radius);
    Widget glass = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.glassTop, colors.glassBottom],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (blur && colors.glossy) {
      glass = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: glass,
      );
    }
    return Padding(
      padding: margin,
      child: CustomPaint(
        painter: colors.glossy ? _ShadowPainter(colors.shadow, radius) : null,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: shape,
            border: Border.all(color: colors.rim, width: colors.edge),
          ),
          child: ClipRRect(borderRadius: shape, child: glass),
        ),
      ),
    );
  }
}

/// A soft shadow around a panel but not under it, where it would show
/// through the glass and make it look dirty.
class _ShadowPainter extends CustomPainter {
  _ShadowPainter(this.color, this.radius);

  final Color color;
  final Radius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(box, radius);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(box.inflate(60))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.shift(const Offset(0, 7)),
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      old.color != color || old.radius != radius;
}

/// Rows on one sheet of glass.
class GlassRows extends StatelessWidget {
  const GlassRows({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => GlassPanel(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// The floating bar at the foot of a page, holding its main action.
class GlassDock extends StatelessWidget {
  const GlassDock({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: GlassPanel(
          margin: const EdgeInsets.fromLTRB(
            AppSpace.page,
            0,
            AppSpace.page,
            10,
          ),
          padding: const EdgeInsets.all(8),
          radius: const Radius.circular(36),
          blur: true,
          child: child,
        ),
      ),
    ),
  );
}

/// Paints a bubble of [color] filling its box: round when the box is square,
/// a long one otherwise.
class BubblePainter extends CustomPainter {
  const BubblePainter({
    required this.color,
    required this.colors,
    this.tinted = false,
    this.shadow = true,
  });

  final Color color;
  final AppColors colors;

  /// A solid colour with light text on it, rather than clear water.
  final bool tinted;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final h = size.shortestSide;
    final shape = RRect.fromRectAndRadius(box, Radius.circular(h / 2));
    if (!colors.glossy) {
      canvas
        ..drawRRect(shape, Paint()..color = color)
        ..drawRRect(
          shape.deflate(colors.edge / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = colors.edge
            ..color = colors.rim,
        );
      return;
    }
    if (shadow) {
      canvas.drawRRect(
        shape.shift(Offset(0, h * 0.07)),
        Paint()
          ..color = tinted
              ? Color.lerp(
                  color,
                  colors.shadow.withValues(alpha: 1),
                  0.3,
                )!.withValues(alpha: 0.32)
              : colors.shadow
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.09),
      );
    }
    final light = Color.lerp(
      color,
      colors.shine,
      tinted ? 0.1 : 0.75 * colors.sunlight,
    )!;
    canvas
      ..drawRRect(
        shape,
        Paint()
          ..shader = ui.Gradient.linear(box.topLeft, box.bottomRight, [
            light,
            color,
          ]),
      )
      ..save()
      ..clipRRect(shape);
    // Light gathered at the foot, as in a real bubble.
    final foot = Offset(size.width / 2, size.height * 1.12);
    canvas
      ..drawCircle(
        foot,
        h * 0.5,
        Paint()
          ..shader = ui.Gradient.radial(
            foot,
            h * 0.5,
            [
              for (final a in const [0.5, 0.36, 0.2, 0.08, 0.02, 0.0])
                colors.shine.withValues(
                  alpha: a * (tinted ? 0.7 : colors.sunlight),
                ),
            ],
            const [0, 0.25, 0.5, 0.72, 0.88, 1],
          ),
      )
      ..restore();
    // The window reflected near the top left edge.
    final gleam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = h * 0.055
      ..color = colors.shine.withValues(
        alpha: tinted ? 0.6 : 0.95 * (0.4 + 0.6 * colors.sunlight),
      );
    final curve = Rect.fromCircle(
      center: Offset(h / 2, h / 2),
      radius: h * 0.39,
    );
    canvas
      ..drawArc(curve, math.pi * 1.1, math.pi * 0.27, false, gleam)
      ..drawArc(curve, math.pi * 1.46, 0.01, false, gleam)
      ..drawRRect(
        shape.deflate(0.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = tinted ? colors.shine.withValues(alpha: 0.35) : colors.line,
      );
  }

  @override
  bool shouldRepaint(BubblePainter old) =>
      old.color != color ||
      old.colors != colors ||
      old.tinted != tinted ||
      old.shadow != shadow;
}

/// Water filling its box to [level], from 0 to 1, and rising smoothly when
/// the level does. Put it behind content.
class WaterLevel extends StatelessWidget {
  const WaterLevel({super.key, required this.level});

  final double level;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (!colors.glossy) return const SizedBox.shrink();
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: level.clamp(0, 1)),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) =>
            CustomPaint(painter: _LevelPainter(value, colors.water)),
      ),
    );
  }
}

class _LevelPainter extends CustomPainter {
  _LevelPainter(this.level, this.color);

  final double level;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (level <= 0) return;
    const wave = 5.0;
    final y = (size.height + wave) * (1 - level) - wave;
    for (final (shift, alpha) in const [(0.0, 0.55), (2.2, 0.75)]) {
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 8; x += 8) {
        path.lineTo(
          x,
          y + wave + wave * math.sin(x / size.width * math.pi * 3 + shift),
        );
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(_LevelPainter old) =>
      old.level != level || old.color != color;
}
