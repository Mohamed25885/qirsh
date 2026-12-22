import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';

/// The motion layer (docs/design/theme.md, "Motion"; canvas board
/// CompMotion): the durations and curves, and the one switch that turns it
/// all off. Every animation in the app gets its duration from [duration] (or
/// asks [off]), so the system's Reduce motion (`disableAnimations`) stops them
/// all at once.
abstract final class Motion {
  /// A choice, a dialog, a sheet closing, tab content.
  static const short = Duration(milliseconds: 200);

  /// The nav pill, a new Entry dropping in, a deleted row leaving.
  static const medium = Duration(milliseconds: 250);

  /// A screen opening, a sheet opening.
  static const long = Duration(milliseconds: 300);

  /// A row lifting when a reorder starts.
  static const lift = Duration(milliseconds: 150);

  /// The other rows making room in a reorder. (Flutter's list fixes this at
  /// 250 ms and can't be told otherwise, so it is the board's number only.)
  static const reorderMove = Duration(milliseconds: 200);

  /// Bars filling when a screen opens.
  static const fill = Duration(milliseconds: 600);

  /// How long a new Entry's row glows before it settles.
  static const glow = Duration(milliseconds: 1200);

  /// How long an Entry just added or deleted counts as news, so its row
  /// animates once and not again when the feed rebuilds or is reopened.
  static const recentEntryWindow = Duration(seconds: 2);

  /// Things arriving: a screen or sheet opening, a new Entry, a dialog, bars
  /// filling.
  static const Curve emphasizedDecelerate = Easing.emphasizedDecelerate;

  /// A screen or sheet leaving.
  static const Curve emphasizedAccelerate = Easing.emphasizedAccelerate;

  /// Things moving between places: the pill, a fold, a cross-fade.
  static const Curve standard = Easing.standard;

  /// Things leaving: a deleted row.
  static const Curve accelerate = Easing.standardAccelerate;

  /// The distance a screen slides in, from the end.
  static const double shift = 24;

  /// True when the system asks for no animation. The one place that decides.
  static bool off(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// +1 toward the end edge in left-to-right, -1 in right-to-left: the sign
  /// for a horizontal offset that points at the end.
  static double endSign(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;

  /// [d], or zero when animation is off.
  static Duration duration(BuildContext context, Duration d) =>
      off(context) ? Duration.zero : d;

  /// The sheet transition: [long] in, [short] out, the scrim fading with it.
  static AnimationStyle sheet(BuildContext context) => off(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: long,
          reverseDuration: short,
          curve: emphasizedDecelerate,
          reverseCurve: emphasizedAccelerate,
        );
}

/// Leaves the text field being typed in, before something opens over it. A
/// closing route gives the focus back to the last field, and that scrolls the
/// form to it.
void _dropFocus() => FocusManager.instance.primaryFocus?.unfocus();

/// The system date picker, opened without the form jumping when it closes.
Future<DateTime?> showMotionDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  _dropFocus();
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
  );
}

/// The system time picker, opened the same way. Always 24 hours, as times are
/// shown everywhere in the app.
Future<TimeOfDay?> showMotionTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
}) {
  _dropFocus();
  return showTimePicker(
    context: context,
    initialTime: initialTime,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
}

/// Opens a bottom sheet with the motion layer's transition.
Future<T?> showMotionSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool showDragHandle = false,
  bool enableDrag = true,
  Color? backgroundColor,
  ShapeBorder? shape,
}) {
  _dropFocus();
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    isScrollControlled: isScrollControlled,
    showDragHandle: showDragHandle,
    enableDrag: enableDrag,
    backgroundColor: backgroundColor,
    shape: shape,
    sheetAnimationStyle: Motion.sheet(context),
  );
}

/// Opens a dialog that fades in from 94% scale in 200 ms.
Future<T?> showMotionDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final off = Motion.off(context);
  _dropFocus();
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: off ? Duration.zero : Motion.short,
    pageBuilder: (context, _, _) => SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (context, animation, _, child) {
      if (off) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Motion.emphasizedDecelerate,
        reverseCurve: Motion.accelerate,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// A section that comes and goes: its height folds (200 ms) instead of
/// jumping. [show] false leaves nothing behind.
class Fold extends StatelessWidget {
  const Fold({super.key, required this.show, required this.child});

  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) => Motion.off(context)
      // AnimatedSize can't take a zero duration (it re-lays itself out).
      ? (show ? child : const SizedBox.shrink())
      : AnimatedSize(
          duration: Motion.short,
          curve: Motion.standard,
          alignment: AlignmentDirectional.topCenter,
          child: show ? child : const SizedBox(width: double.infinity),
        );
}

/// A fill that slides to the [index]th of [count] equal slots (the nav pill,
/// a segmented control). Put it under the labels, in a Stack that is as big
/// as the row. A negative [index] shows nothing.
class SlidingFill extends StatelessWidget {
  const SlidingFill({
    super.key,
    required this.index,
    required this.count,
    required this.duration,
    required this.decoration,
  });

  final int index;
  final int count;
  final Duration duration;
  final Decoration decoration;

  @override
  Widget build(BuildContext context) {
    if (index < 0 || count < 1) return const SizedBox.shrink();
    // -1 is the start edge and 1 the end edge, so RTL mirrors by itself.
    final x = count == 1 ? 0.0 : -1 + 2 * index / (count - 1);
    return AnimatedAlign(
      duration: Motion.duration(context, duration),
      curve: Motion.standard,
      alignment: AlignmentDirectional(x, 0),
      child: FractionallySizedBox(
        widthFactor: 1 / count,
        heightFactor: 1,
        child: DecoratedBox(decoration: decoration),
      ),
    );
  }
}

/// Tab content: the old content fades out, then the new fades in (200 ms),
/// so totals never blend. [id] changes with the tab.
class FadeThroughSwitcher extends StatelessWidget {
  const FadeThroughSwitcher({super.key, required this.id, required this.child});

  final Object id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyed = KeyedSubtree(key: ValueKey(id), child: child);
    if (Motion.off(context)) return keyed;
    return PageTransitionSwitcher(
      duration: Motion.short,
      // The package's FadeThroughTransition fixes the scale at 0.92; the board
      // says 0.98.
      transitionBuilder: (child, animation, secondary) => FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0).animate(
          CurvedAnimation(
            parent: secondary,
            curve: const Interval(0, 0.3, curve: Curves.linear),
          ),
        ),
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0.3, 1, curve: Curves.linear),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.98, end: 1).animate(
              CurvedAnimation(parent: animation, curve: Motion.standard),
            ),
            child: child,
          ),
        ),
      ),
      child: keyed,
    );
  }
}

/// A hero number that cross-fades when it changes. It never counts up.
class CrossFade extends StatelessWidget {
  const CrossFade({super.key, required this.value, required this.child});

  /// Changes when the number does.
  final Object value;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.duration(context, Motion.short),
    switchInCurve: Motion.standard,
    switchOutCurve: Motion.standard,
    layoutBuilder: (current, previous) => Stack(
      alignment: AlignmentDirectional.centerStart,
      children: [...previous, ?current],
    ),
    child: KeyedSubtree(key: ValueKey(value), child: child),
  );
}

/// How long ReorderableListView's drag animation runs (fixed by Flutter).
const _dragClock = Duration(milliseconds: 250);

/// Lifts a row being dragged in a ReorderableListView: 1.02 scale and a
/// primary outline, no shadow. Pass as `proxyDecorator`.
Widget liftRow(
  BuildContext context,
  Widget child,
  int index,
  Animation<double> animation,
) {
  final primary = Theme.of(context).colorScheme.primary;
  DecoratedBox outlined(Color colour) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: colour, width: 2),
    ),
    child: child,
  );
  if (Motion.off(context)) return outlined(primary);
  // The list's drag clock runs [_dragClock]; the lift is its first part. On
  // the drop that clock runs back, so the scale settles to 1 and the outline
  // fades with it: nothing snaps when the real row takes over.
  final lift = Interval(
    0,
    Motion.lift.inMilliseconds / _dragClock.inMilliseconds,
    curve: Motion.standard,
  );
  return ScaleTransition(
    scale: Tween<double>(
      begin: 1,
      end: 1.02,
    ).animate(CurvedAnimation(parent: animation, curve: lift)),
    child: AnimatedBuilder(
      animation: animation,
      builder: (_, _) =>
          outlined(primary.withValues(alpha: lift.transform(animation.value))),
    ),
  );
}
