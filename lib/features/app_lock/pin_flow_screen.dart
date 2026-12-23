import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/pin_stepper.dart';
import '../../core/widgets/qirsh_sheet.dart';
import 'app_lock_providers.dart';
import 'pin_entry.dart';

enum PinFlow {
  /// A PIN for the first time, then the fingerprint is offered.
  set,

  /// The current PIN, then a new one.
  change,

  /// The current PIN, and App Lock goes off.
  turnOff,
}

/// Opens [flow]'s steps. Returns whether they were finished.
Future<bool> showPinFlow(BuildContext context, PinFlow flow) async =>
    await Navigator.of(
      context,
    ).push(MotionPageRoute<bool>(builder: (_) => PinFlowScreen(flow: flow))) ??
    false;

/// The PIN steps on one screen (canvas PinSet, PinMismatch, PinChange,
/// PinFingerprint).
class PinFlowScreen extends ConsumerStatefulWidget {
  const PinFlowScreen({super.key, required this.flow});

  final PinFlow flow;

  @override
  ConsumerState<PinFlowScreen> createState() => _PinFlowScreenState();
}

enum _Step { current, choose, repeat, done }

class _PinFlowScreenState extends ConsumerState<PinFlowScreen> {
  late _Step _step = widget.flow == PinFlow.set ? _Step.choose : _Step.current;

  /// The PIN just chosen, to repeat.
  String _chosen = '';

  /// The digit that started choosing over, after the PINs didn't match.
  String _first = '';

  AppLockNotifier get _lock => ref.read(appLockProvider.notifier);

  Future<bool> _checkCurrent(String pin) async {
    if (widget.flow == PinFlow.turnOff) {
      final off = await _lock.turnOff(pin);
      if (off && mounted) Navigator.of(context).pop(true);
      return off;
    }
    final right = await _lock.check(pin);
    if (right && mounted) setState(() => _step = _Step.choose);
    return right;
  }

  Future<String?> _choose(String pin) async {
    setState(() {
      _chosen = pin;
      _step = _Step.repeat;
    });
    return null;
  }

  Future<String?> _repeat(String pin) async {
    if (pin != _chosen) return context.tr('pinMismatch');
    await _lock.setPin(pin);
    if (!mounted) return null;
    if (widget.flow == PinFlow.set) await _offerFingerprint();
    if (mounted) Navigator.of(context).pop(true);
    return null;
  }

  Future<void> _offerFingerprint() async {
    if (!await ref.read(biometricsProvider).available() || !mounted) return;
    setState(() => _step = _Step.done);
    final use = await showQirshSheet<bool>(
      context,
      builder: (_) => const _FingerprintSheet(),
    );
    if (use != true || !mounted) return;
    // The PIN is on already: a failure here is told, and the flow still ends.
    final words = fingerprintWords(context);
    await saveOrShowError(
      context,
      () => _lock.setFingerprint(true, words: words),
    );
  }

  @override
  Widget build(BuildContext context) {
    final change = widget.flow == PinFlow.change;
    final top = Column(
      children: [
        if (change) ...[
          PinStepper(
            steps: [
              context.tr('pinStepCurrent'),
              context.tr('pinStepNew'),
              context.tr('pinStepRepeat'),
            ],
            current: switch (_step) {
              _Step.current => 0,
              _Step.choose => 1,
              _ => 2,
            },
          ),
          const SizedBox(height: 22),
        ],
        LockTile(icon: _step == _Step.done ? Icons.check : Icons.lock_outline),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        leading: widget.flow == PinFlow.set ? const CloseButton() : null,
      ),
      body: SafeArea(
        child: switch (_step) {
          _Step.current => CurrentPinEntry(
            top: top,
            title: context.tr('pinCurrentTitle'),
            subtitle: context.tr(change ? 'pinCurrentHint' : 'pinOffHint'),
            onPin: _checkCurrent,
          ),
          _Step.choose => PinEntry(
            key: ValueKey('choose$_first'),
            top: top,
            title: context.tr(change ? 'pinNewTitle' : 'setPin'),
            subtitle: context.tr('pinSetHint'),
            hint: ref.digits(context.tr('pinLength')),
            initial: _first,
            onDone: _choose,
          ),
          _Step.repeat => PinEntry(
            key: const ValueKey('repeat'),
            top: top,
            title: context.tr('pinRepeatTitle'),
            subtitle: context.tr('pinRepeatHint'),
            length: _chosen.length,
            onDone: _repeat,
            onRetry: (digit) => setState(() {
              _first = digit;
              _step = _Step.choose;
            }),
          ),
          _Step.done => Align(
            alignment: const Alignment(0, -0.6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                top,
                const SizedBox(height: 20),
                Text(
                  context.tr('pinSetDone'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
        },
      ),
    );
  }
}

/// "Use your fingerprint too?", after the first PIN.
class _FingerprintSheet extends ConsumerWidget {
  const _FingerprintSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.secondaryContainer,
              ),
              child: Icon(
                ref.biometricIcon,
                size: 34,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            ref.biometric(context, 'fingerprintTitle'),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge!.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 6),
          Text(
            ref.biometric(context, 'fingerprintBody'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 28),
          PillButton(
            label: ref.biometric(context, 'useFingerprint'),
            icon: ref.biometricIcon,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 6),
          PillButton(
            label: context.tr('notNow'),
            kind: PillKind.ghost,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}
