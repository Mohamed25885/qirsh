import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/widgets/qirsh_mark.dart';
import '../../data/providers.dart';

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

/// The animated splash (ADR 0030; docs/design/theme.md, "Brand"): the Ledger Q
/// drawn in from the start side, the wordmark fading up, then a 200 ms fade
/// through to whatever the app shows. It lays itself over [child] on a cold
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
  bool _drawn = false;
  bool _leaving = false;
  bool _started = false;

  static const drawing = Duration(milliseconds: 1000);

  /// The mark's 100 box is 160 logical pixels, and the middle of what it
  /// covers sits on the middle of the screen: the native splash image is
  /// rendered the same way (test/tool/render_brand_test.dart).
  static const _unit = 1.6;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !ref.read(splashPendingProvider)) return;
    _started = true;
    if (Motion.off(context)) {
      // Reduce motion: no drawing, the finished frame fades out in 200 ms.
      _draw.value = 1;
      _drawn = true;
      _maybeLeave();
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
    // shortcut: a plain fade. #17's App Lock hands the mark over with a Hero
    // into the lock icon here, when the app opens locked; until it exists
    // there is nothing to fly to.
    _out.forward().then((_) {
      if (mounted) ref.read(splashPendingProvider.notifier).done();
    });
  }

  @override
  void dispose() {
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
              animation: Listenable.merge([_draw, _out]),
              builder: (context, _) => Opacity(
                opacity: 1 - Motion.standard.transform(_out.value),
                child: _frame(context, _draw.value),
              ),
            ),
          ),
      ],
    );
  }

  Widget _frame(BuildContext context, double t) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const curve = Motion.emphasizedDecelerate;
    final word = _span(t, 720, 1000, curve);
    // The first line starts at 0, the next 80 ms later, each 280 ms long.
    final lines = [
      for (var i = 0; i < 4; i++) _span(t, 80 * i, 80 * i + 280, curve),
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
                child: QirshMark(
                  size: box,
                  lines: lines,
                  tail: _span(t, 500, 700, curve),
                ),
              ),
            ),
            Align(
              child: Transform.translate(
                offset: Offset(
                  0,
                  bounds.height / 2 * _unit + 44 + (1 - word) * 10,
                ),
                child: Opacity(opacity: word, child: const _Wordmark()),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: Opacity(
                  opacity: word,
                  child: Text(
                    context.tr('splashEncrypted'),
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: 12,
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
