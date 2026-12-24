import 'dart:async';
import 'dart:math';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_lock.dart';
import '../../core/digits.dart';
import '../../core/widgets/pin_stepper.dart';
import 'app_lock_providers.dart';

/// The words Android's fingerprint dialog shows.
FingerprintWords fingerprintWords(BuildContext context) => (
  title: context.tr('appTitle'),
  reason: context.tr('fingerprintReason'),
  cancel: context.tr('usePin'),
);

/// The round lock tile over the PIN screens' title; App Lock itself wears the
/// mark instead (docs/design/theme.md).
class LockTile extends StatelessWidget {
  const LockTile({super.key, this.icon = Icons.lock_outline});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.primaryContainer,
      ),
      child: Icon(icon, size: 28, color: scheme.onPrimaryContainer),
    );
  }
}

/// A PIN being typed on Qirsh's own keypad: [top], a title, the dots and the
/// keys (canvas AppLock, PinSet, PinMismatch, PinChange).
class PinEntry extends ConsumerStatefulWidget {
  const PinEntry({
    super.key,
    required this.top,
    required this.title,
    required this.subtitle,
    required this.onDone,
    this.length,
    this.hint,
    this.initial = '',
    this.blocked,
    this.onRetry,
    this.onFingerprint,
  });

  final Widget top;
  final String title;
  final String subtitle;

  /// Takes the whole PIN; what it returns is shown in amber, null is right.
  final Future<String?> Function(String pin) onDone;

  /// The PIN's length when it is known: the last digit then finishes it. Null
  /// takes 4 to 6 digits, with a key to finish.
  final int? length;

  /// The muted line under the dots.
  final String? hint;

  /// What is already typed.
  final String initial;

  /// Why no digit can be typed now, shown in amber.
  final String? blocked;

  /// Takes the first digit typed after a wrong PIN, when that starts the
  /// steps over; null just clears the dots.
  final ValueChanged<String>? onRetry;

  /// The fingerprint key, when it can be used.
  final VoidCallback? onFingerprint;

  @override
  ConsumerState<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends ConsumerState<PinEntry> {
  static const _min = 4;
  static const _max = 6;

  late String _pin = widget.initial;
  String? _error;
  bool _busy = false;

  int get _full => widget.length ?? _max;

  void _digit(String d) {
    if (_busy || widget.blocked != null) return;
    HapticFeedback.selectionClick();
    if (_error != null) {
      if (widget.onRetry != null) return widget.onRetry!(d);
      _error = null;
      _pin = '';
    }
    setState(() => _pin += d);
    if (_pin.length == _full) _finish();
  }

  void _delete() {
    if (_busy) return;
    setState(() {
      _pin = _error != null || _pin.isEmpty
          ? ''
          : _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _finish() async {
    setState(() => _busy = true);
    String? error;
    try {
      error = await widget.onDone(_pin);
    } catch (e) {
      debugPrint('PIN failed: ${e.runtimeType}');
      if (mounted) error = context.tr('saveFailed');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final height = MediaQuery.sizeOf(context).height;
    final amber = widget.blocked ?? _error;
    final count = max(widget.length ?? _min, _pin.length);
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  widget.top,
                  const SizedBox(height: 20),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge!.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    // How many, never which.
                    label: context.tr(
                      'pinDigitsEntered',
                      args: [ref.digits('${_pin.length}')],
                    ),
                    liveRegion: true,
                    child: PinDots(
                      filled: _pin.length,
                      count: count,
                      mismatch: amber != null,
                      message: amber,
                      hint: widget.hint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        _PinPad(
          keyHeight: (height * 0.075).clamp(44, 64),
          onDigit: _digit,
          onDelete: _delete,
          corner: widget.length == null
              ? (_pin.length >= _min && !_busy && _error == null
                    ? (Icons.check, context.tr('done'), _finish)
                    : null)
              : widget.onFingerprint == null
              ? null
              : (
                  ref.biometricIcon,
                  ref.biometric(context, 'useFingerprint'),
                  widget.onFingerprint!,
                ),
        ),
        SizedBox(height: height * 0.05),
      ],
    );
  }
}

/// The keypad: 1 to 9, then the [corner] key, 0 and delete. It keeps this
/// order in Arabic too, as a phone's does.
class _PinPad extends ConsumerWidget {
  const _PinPad({
    required this.keyHeight,
    required this.onDigit,
    required this.onDelete,
    this.corner,
  });

  final double keyHeight;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final (IconData, String, VoidCallback)? corner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget key({
      required Widget child,
      required String label,
      required VoidCallback onTap,
      Color color = Colors.transparent,
      Key? id,
    }) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: 86,
        height: keyHeight,
        child: Material(
          key: id,
          color: color,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Center(child: child),
          ),
        ),
      ),
    );
    Widget digit(String d) => key(
      id: Key('pinKey.$d'),
      label: ref.digits(d),
      onTap: () => onDigit(d),
      color: scheme.surfaceContainerLow,
      child: FittedBox(
        child: Text(
          ref.digits(d),
          style: theme.textTheme.headlineSmall!.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w300,
          ),
        ),
      ),
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        spacing: 14,
        children: [
          for (final row in ['123', '456', '789'])
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 22,
              children: [for (final d in row.split('')) digit(d)],
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 22,
            children: [
              if (corner case (final icon, final label, final onTap))
                key(
                  id: const Key('pinKey.corner'),
                  label: label,
                  onTap: onTap,
                  child: Icon(icon, size: 28, color: scheme.primary),
                )
              else
                const SizedBox(width: 86),
              digit('0'),
              key(
                id: const Key('pinKey.delete'),
                label: context.tr('deleteDigit'),
                onTap: onDelete,
                child: Icon(
                  Icons.chevron_left,
                  size: 28,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks for the PIN App Lock has now, and counts down while too many wrong
/// ones make it wait. [onPin] says whether it was right.
class CurrentPinEntry extends ConsumerStatefulWidget {
  const CurrentPinEntry({
    super.key,
    required this.top,
    required this.title,
    required this.subtitle,
    required this.onPin,
    this.onFingerprint,
  });

  final Widget top;
  final String title;
  final String subtitle;
  final Future<bool> Function(String pin) onPin;
  final VoidCallback? onFingerprint;

  @override
  ConsumerState<CurrentPinEntry> createState() => _CurrentPinEntryState();
}

class _CurrentPinEntryState extends ConsumerState<CurrentPinEntry> {
  Timer? _ticker;
  Duration _wait = Duration.zero;

  /// Reads the wait, and again every second until it is over.
  void _tick() {
    if (!mounted) return;
    setState(() => _wait = ref.read(appLockProvider.notifier).wait());
    _ticker?.cancel();
    _ticker = _wait > Duration.zero
        ? Timer(const Duration(seconds: 1), _tick)
        : null;
  }

  @override
  void initState() {
    super.initState();
    // Not while building: reading the wait may correct what is stored.
    WidgetsBinding.instance.addPostFrameCallback((_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String get _countdown {
    final s = (_wait.inMilliseconds / 1000).ceil();
    return '${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => PinEntry(
    top: widget.top,
    title: widget.title,
    subtitle: widget.subtitle,
    length: ref.watch(appLockProvider.select((s) => s.lock?.pinLength)) ?? 4,
    blocked: _wait > Duration.zero
        ? context.tr('pinWait', args: [ref.digits(_countdown)])
        : null,
    onFingerprint: widget.onFingerprint,
    onDone: (pin) async {
      final wrong = context.tr('pinWrong');
      if (await widget.onPin(pin)) return null;
      _tick();
      return wrong;
    },
  );
}
