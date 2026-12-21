import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/widgets/qirsh_mark.dart';
import '../../data/providers.dart';
import '../app_lock/app_lock_gate.dart';
import '../app_lock/app_lock_providers.dart';

/// True until the splash has handed off, once per process: a cold start. It is
/// the only state the splash keeps, so a resume (the same process, the same
/// container) never shows it again.
final splashPendingProvider = NotifierProvider<SplashPending, bool>(
  SplashPending.new,
);

class SplashPending extends Notifier<bool> {
  @override
  bool build() => true;

  void done() => state = false;
}

/// Whether the app can show something: its settings have loaded (or failed to,
/// and the error screen is next). The splash waits for this, holding its last
/// frame, and never longer.
final appReadyProvider = Provider<bool>((ref) {
  final settings = ref.watch(settingsProvider);
  return settings.hasValue || settings.hasError;
});

/// The animated splash (ADR 0029; docs/design/theme.md, "Brand"): the Ledger Q
/// drawn in from the start side, the wordmark fading up, then a 200 ms fade
/// through to whatever the app shows; when that is App Lock, the mark flies
/// into the lock screen's instead (300 ms). It lays itself over [child] on a cold
/// start and is gone for good after that.
class ColdStartSplash extends ConsumerStatefulWidget {
  const ColdStartSplash({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ColdStartSplash> createState() => _ColdStartSplashState();
}

class _ColdStartSplashState extends ConsumerState<ColdStartSplash>
    with TickerProviderStateMixin {
  /// 0 to 1 over [drawing]: the lines, the tail, then the wordmark.
  late final _draw = AnimationController(
    vsync: this,
    duration: drawing,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The fade through, 200 ms.
  late final _out = AnimationController(
    vsync: this,
    duration: Motion.short,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// Reduce motion: the wordmark and the note fade in over 200 ms.
  late final _fadeIn = AnimationController(
    vsync: this,
    duration: Motion.short,
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _reduced = false;
  bool _drawn = false;
  bool _leaving = false;
  bool _started = false;

  final _markKey = GlobalKey(debugLabel: 'splashMark');

  /// The mark's way to the lock screen's, when the app opens locked.
  RectTween? _flight;

  // The timeline (ms), as the design of record: the lines 280 ms each, 80 ms
  // apart (0 to 520); the tail 500 to 700; the wordmark 720 to 1000, rising 10.
  static const _lineMs = 280;
  static const _lineGapMs = 80;
  static const _tailFromMs = 500;
  static const _tailToMs = 700;
  static const _wordFromMs = 720;
  static const _wordToMs = 1000;
  static const drawing = Duration(milliseconds: _wordToMs);
  static const _wordRise = 10.0;

  /// Below the mark's coverage to the wordmark's middle, from the bottom edge
  /// to the note, and the note's size.
  static const _wordGap = 44.0;
  static const _noteBottom = 32.0;
  static const _noteSize = 12.0;

  /// The mark's 100 box is 160 logical pixels, and the middle of what it
  /// covers sits on the middle of the screen: the native splash image is
  /// rendered the same way (test/tool/render_brand_test.dart).
  static const _unit = 1.6;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !ref.read(splashPendingProvider)) return;
    _started = true;
    // Read once, at the cold start: the splash lasts about a second, so a
    // change of Reduce motion inside it doesn't matter.
    _reduced = Motion.off(context);
    if (_reduced) {
      // The mark shows at once, as the native splash has it (no flash); the
      // wordmark and the note fade in over 200 ms.
      _fadeIn.forward().then((_) {
        _drawn = true;
        _maybeLeave();
      });
    } else {
      _draw.forward().then((_) {
        _drawn = true;
        _maybeLeave();
      });
    }
  }

  /// It never adds a delay: it leaves the moment it is drawn and the app is
  /// ready, whichever comes last.
  void _maybeLeave() {
    if (!mounted || _leaving || !_drawn || !ref.read(appReadyProvider)) return;
    _leaving = true;
    if (ref.read(appLockProvider).locked && !_reduced) {
      final from = _rectOf(_markKey), to = _rectOf(lockMarkKey);
      if (from != null && to != null) {
        setState(() => _flight = RectTween(begin: from, end: to));
        _out.duration = Motion.long;
      }
    }
    _out.forward().then((_) {
      if (mounted) ref.read(splashPendingProvider.notifier).done();
    });
  }

  /// Where the widget with [key] is, on this splash.
  Rect? _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(
          Offset.zero,
          ancestor: context.findRenderObject(),
        ) &
        box.size;
  }

  @override
  void dispose() {
    _fadeIn.dispose();
    _draw.dispose();
    _out.dispose();
    super.dispose();
  }

  /// [t] (0 to 1 of [drawing]) mapped to the part from [from] to [to] ms.
  static double _span(double t, int from, int to, [Curve? curve]) {
    final ms = t * drawing.inMilliseconds;
    final p = ((ms - from) / (to - from)).clamp(0.0, 1.0);
    return curve?.transform(p) ?? p;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appReadyProvider, (_, _) => _maybeLeave());
    final pending = ref.watch(splashPendingProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (pending)
          IgnorePointer(
            ignoring: _leaving,
            child: AnimatedBuilder(
              animation: Listenable.merge([_draw, _out, _fadeIn]),
              builder: (context, _) {
                final flight = _flight;
                final frame = Opacity(
                  opacity: 1 - Motion.standard.transform(_out.value),
                  child: _frame(context),
                );
                if (flight == null) return frame;
                final rect = flight.transform(
                  Motion.emphasizedDecelerate.transform(_out.value),
                )!;
                return Stack(
                  children: [
                    frame,
                    Positioned.fromRect(
                      rect: rect,
                      child: QirshMark(size: rect.width),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _frame(BuildContext context) {
    final t = _draw.value;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const curve = Motion.emphasizedDecelerate;
    final word = _reduced
        ? _fadeIn.value
        : _span(t, _wordFromMs, _wordToMs, curve);
    final lines = [
      for (var i = 0; i < 4; i++)
        _reduced
            ? 1.0
            : _span(t, _lineGapMs * i, _lineGapMs * i + _lineMs, curve),
    ];
    final bounds = QirshMarkPainter.bounds;
    const box = 100 * _unit;
    // A Material, so text here has a style (this lies above the Navigator).
    return Material(
      key: const Key('splash'),
      color: scheme.surface,
      child: SafeArea(
        child: Stack(
          children: [
            // The middle of the mark's coverage on the middle of the screen.
            Align(
              child: Transform.translate(
                offset: Offset(
                  (50 - bounds.center.dx) * _unit,
                  (50 - bounds.center.dy) * _unit,
                ),
                child: Opacity(
                  // Its own copy is on its way to the lock screen.
                  opacity: _flight == null ? 1 : 0,
                  child: QirshMark(
                    key: _markKey,
                    size: box,
                    lines: lines,
                    tail: _reduced
                        ? 1
                        : _span(t, _tailFromMs, _tailToMs, curve),
                  ),
                ),
              ),
            ),
            Align(
              child: Transform.translate(
                offset: Offset(
                  0,
                  bounds.height / 2 * _unit + _wordGap + (1 - word) * _wordRise,
                ),
                child: Opacity(opacity: word, child: const _Wordmark()),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: _noteBottom),
                child: Opacity(
                  opacity: word,
                  child: Text(
                    context.tr('splashEncrypted'),
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: _noteSize,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Qirsh قرش": Plex Sans Light and Plex Sans Arabic Light, always in this
/// order, as a lockup, in either language.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    // A lockup, not reading text: it ignores the text scale and shrinks to fit.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Qirsh',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans',
                  fontWeight: FontWeight.w300,
                  fontSize: 30,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'قرش',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontWeight: FontWeight.w300,
                  fontSize: 30,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
