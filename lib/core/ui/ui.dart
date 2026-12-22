import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

export 'glass.dart';

/// Shows [child] on a sheet of glass that rises from the bottom.
Future<T?> showAppSheet<T>(BuildContext context, Widget child) {
  final colors = context.colors;
  const shape = BorderRadius.vertical(top: AppRadius.sheet);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.light.foreground.withValues(alpha: 0.3),
    elevation: 0,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: colors.surface.withValues(alpha: colors.glossy ? 0.93 : 1),
          shape: RoundedRectangleBorder(
            borderRadius: shape,
            side: BorderSide(color: colors.rim, width: colors.edge),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.86,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 10, bottom: 14),
                        width: 40,
                        height: 5,
                        decoration: ShapeDecoration(
                          color: colors.line,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    Flexible(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Keeps content readable on tablets and in landscape.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.max = 640});

  final Widget child;
  final double max;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: max),
      child: child,
    ),
  );
}

/// The name of a group of content, in the same place on every screen.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.padding});

  final String text;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding:
        padding ??
        const EdgeInsets.fromLTRB(AppSpace.page, 24, AppSpace.page, 10),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

/// A short word in a coloured pill, for a state worth noticing.
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, required this.fill, required this.ink});

  final String label;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
