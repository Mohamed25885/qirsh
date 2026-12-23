import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/qirsh_mark.dart';
import '../splash/splash_screen.dart';
import 'app_lock_providers.dart';
import 'pin_entry.dart';

/// Whether Qirsh isn't in front, so what it shows is hidden from the app
/// switcher (ADR 0042).
final appCoveredProvider = NotifierProvider<AppCovered, bool>(AppCovered.new);

class AppCovered extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool covered) => state = covered;
}

/// Locks the app when it leaves the screen, and keeps the phone's back button
/// from reaching the screens under the lock. It sits above [MaterialApp], so
/// it hears "back" before the app's own screens do.
class AppLockScope extends ConsumerStatefulWidget {
  const AppLockScope({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockScope> createState() => _AppLockScopeState();
}

class _AppLockScopeState extends ConsumerState<AppLockScope>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref
        .read(appCoveredProvider.notifier)
        .set(state != AppLifecycleState.resumed);
    // Inactive alone is not leaving: the fingerprint dialog or the
    // notification shade is in front.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      ref.read(appLockProvider.notifier).lockNow();
    }
  }

  @override
  Future<bool> didPopRoute() async {
    if (!ref.read(appLockProvider).locked) return false;
    unawaited(SystemNavigator.pop());
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Lays the lock over [child] while the app is locked. The screens under it
/// keep their place, but can't be seen, touched or read out.
class AppLockGate extends ConsumerWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(appLockProvider);
    final hidden = lock.locked || (lock.isOn && ref.watch(appCoveredProvider));
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: hidden,
          child: ExcludeSemantics(excluding: hidden, child: child),
        ),
        if (lock.locked)
          const LockScreen()
        else if (hidden)
          const Material(
            key: Key('appCover'),
            child: Center(child: QirshMark(size: 64)),
          ),
      ],
    );
  }
}

/// Where the lock screen's mark is, for the splash to hand its own over to.
final lockMarkKey = GlobalKey(debugLabel: 'lockMark');

/// "Qirsh is locked": the PIN, or the fingerprint, which it asks for at once
/// (canvas AppLock).
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen>
    with WidgetsBindingObserver {
  bool _asked = false;

  /// Changes when the app is left, so no half-typed PIN waits for the return.
  int _visit = 0;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
      ..addObserver(this)
      ..addPostFrameCallback((_) => _askOnce());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Asked once each time the app comes back, not each time its own dialog
    // closes: a cancelled one would open again for ever.
    if (state == AppLifecycleState.paused) {
      _asked = false;
      setState(() => _visit++);
    }
    if (state == AppLifecycleState.resumed) _askOnce();
  }

  void _askOnce() {
    final life = WidgetsBinding.instance.lifecycleState;
    if (!mounted ||
        _asked ||
        ref.read(splashPendingProvider) ||
        (life != null && life != AppLifecycleState.resumed)) {
      return;
    }
    _asked = true;
    _ask();
  }

  Future<void> _ask() async {
    if (_asking) return;
    _asking = true;
    await ref
        .read(appLockProvider.notifier)
        .unlockWithFingerprint(fingerprintWords(context));
    _asking = false;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(splashPendingProvider, (_, _) => _askOnce());
    final fingerprint = ref.watch(
      appLockProvider.select((s) => s.lock?.fingerprint ?? false),
    );
    return Material(
      key: const Key('lockScreen'),
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: CurrentPinEntry(
          key: ValueKey(_visit),
          top: Opacity(
            // The splash's mark is on its way here.
            opacity: ref.watch(splashPendingProvider) ? 0 : 1,
            child: QirshMark(key: lockMarkKey, size: 64),
          ),
          title: context.tr('lockedTitle'),
          subtitle: fingerprint
              ? ref.biometric(context, 'lockedHint')
              : context.tr('lockedHintPin'),
          onPin: ref.read(appLockProvider.notifier).unlock,
          onFingerprint: fingerprint ? _ask : null,
        ),
      ),
    );
  }
}
