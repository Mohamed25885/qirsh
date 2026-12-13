import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// An app route: the Shared axis X transition. The new screen slides 24 from
/// the end and fades in over 300 ms, mirrored in Arabic; Back reverses it.
/// Under Reduce motion it opens at once. On iOS it keeps Cupertino's slide and
/// its edge back swipe (ADR 0028).
///
/// This is the package `animations`' SharedAxisTransition, redone at the
/// board's distance (it fixes 30) and mirrored for right-to-left (it doesn't).
class MotionPageRoute<T> extends MaterialPageRoute<T> {
  MotionPageRoute({required super.builder, super.fullscreenDialog});

  @override
  Duration get transitionDuration => _duration(Motion.long);

  @override
  Duration get reverseTransitionDuration => _duration(Motion.long);

  // The navigator is set before the controller is made, so a route created
  // anywhere reads the setting of the app it opens in.
  Duration _duration(Duration d) =>
      navigator == null ? d : Motion.duration(navigator!.context, d);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => Theme.of(context).platform == TargetPlatform.iOS
      // Zero durations under Reduce motion already make this instant.
      ? super.buildTransitions(context, animation, secondaryAnimation, child)
      : sharedAxisX(context, animation, secondaryAnimation, child);
}

/// The Shared axis X transform for a route's [child].
Widget sharedAxisX(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (Motion.off(context)) return child;
  final sign = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
  Animation<double> curved(Animation<double> a) => CurvedAnimation(
    parent: a,
    curve: Motion.emphasizedDecelerate,
    reverseCurve: Motion.emphasizedAccelerate,
  );
  // The screen coming in (and going out again on Back).
  final incoming = curved(animation);
  // The screen underneath, leaving toward the start.
  final outgoing = curved(secondaryAnimation);
  return AnimatedBuilder(
    animation: Listenable.merge([incoming, outgoing]),
    child: child,
    builder: (context, child) => Opacity(
      opacity: (1 - outgoing.value).clamp(0.0, 1.0) * incoming.value,
      child: Transform.translate(
        offset: Offset(
          sign * Motion.shift * ((1 - incoming.value) - outgoing.value),
          0,
        ),
        child: child,
      ),
    ),
  );
}
