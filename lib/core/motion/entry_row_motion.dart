import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// A row of the Entries feed. When [isNew] it drops in from above (250 ms,
/// emphasized decelerate) and glows primary, the glow fading over 1.2 s. No
/// bounce. Under Reduce motion it is just the row.
class NewEntryRow extends StatefulWidget {
  const NewEntryRow({
    super.key,
    required this.id,
    required this.isNew,
    required this.child,
  });

  final String id;
  final bool isNew;
  final Widget child;

  @override
  State<NewEntryRow> createState() => _NewEntryRowState();
}

class _NewEntryRowState extends State<NewEntryRow>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.glow,
  );
  bool _played = false;

  // The drop is the first 250 ms of the 1.2 s; the glow holds through it, then
  // fades.
  late final _drop = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      0,
      Motion.medium.inMilliseconds / Motion.glow.inMilliseconds,
      curve: Motion.emphasizedDecelerate,
    ),
  );
  late final _glow = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      Motion.medium.inMilliseconds / Motion.glow.inMilliseconds,
      1,
      curve: Motion.standard,
    ),
  );

  // Before the first build, so the new row never shows at full size first.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybePlay();
  }

  @override
  void didUpdateWidget(NewEntryRow old) {
    super.didUpdateWidget(old);
    _maybePlay();
  }

  void _maybePlay() {
    if (_played || !widget.isNew || Motion.off(context)) return;
    _played = true;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A row that was never new stays a plain row; one that was keeps its
    // wrappers after settling, so nothing under it is rebuilt.
    if (!_played) return widget.child;
    final primary = Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => SizeTransition(
        sizeFactor: _drop,
        child: FadeTransition(
          opacity: _drop,
          child: Transform.translate(
            offset: Offset(0, -14 * (1 - _drop.value)),
            child: DecoratedBox(
              key: Key('glow:${widget.id}'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: primary.withValues(alpha: 0.15 * (1 - _glow.value)),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of a deleted Entry on its way out: it slides toward the end and
/// fades while its space closes (250 ms), then calls [onGone].
class LeavingRow extends StatefulWidget {
  const LeavingRow({super.key, required this.onGone, required this.child});

  final VoidCallback onGone;
  final Widget child;

  @override
  State<LeavingRow> createState() => _LeavingRowState();
}

class _LeavingRowState extends State<LeavingRow>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.medium,
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Motion.accelerate,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(() {
      if (mounted) widget.onGone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sign = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return SizeTransition(
      sizeFactor: ReverseAnimation(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.3, 1, curve: Motion.standard),
        ),
      ),
      child: FadeTransition(
        opacity: ReverseAnimation(_curve),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset.zero,
            end: Offset(sign, 0),
          ).animate(_curve),
          child: widget.child,
        ),
      ),
    );
  }
}
