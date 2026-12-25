import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backup_crypto.dart';
import '../../core/digits.dart';
import '../../core/motion/motion.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/theme.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/step_guide.dart';
import '../../core/widgets/widgets.dart';
import '../../data/merge_repository.dart';
import '../../data/phone_sync.dart';
import '../../domain/merge.dart';
import '../backup/backup_providers.dart';
import '../backup/conflicts_screen.dart';
import '../backup/passphrase_screen.dart';
import '../backup/recovery_code_screen.dart';
import 'sync_phone.dart';
import 'sync_secret_view.dart';
import 'sync_widgets.dart';

/// What the screen shows. The canvas (docs/design/screens, row 30, SyncFlow)
/// says which phone shows what when.
enum _Stage {
  /// The code is being made, or the scanned one connected to.
  opening,
  code,
  scan,
  noCamera,
  connected,
  confirm,
  secret,
  progress,
  done,
  stopped,
}

/// One try, from its code to its end, and what it waits for from the user.
class _Try {
  final stop = Completer<void>();
  ShownSync? shown;
  Completer<bool>? start;
  Completer<BackupSecret?>? secret;
  SyncStep? step;

  /// The user left. Too late once both phones are ready.
  void end() {
    if (stop.isCompleted) return;
    stop.complete();
    unawaited(shown?.close());
    if (start?.isCompleted == false) start!.complete(false);
    if (secret?.isCompleted == false) secret!.complete(null);
  }
}

/// A Sync on this phone, from the code to how it ended (ADR 0064). Pops true
/// when the user is through with it, null when they only went back. On a new
/// phone it pops what arrived as soon as it did, and null after any stop.
class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({super.key, required this.scans, required this.oneWay})
    : newPhone = false;

  /// During Onboarding: this phone has nothing yet, so it scans.
  const SyncScreen.newPhone({super.key})
    : scans = true,
      oneWay = false,
      newPhone = true;

  /// This phone scans the other one's code, instead of showing its own.
  final bool scans;

  /// With a code of its own: only the other phone is updated.
  final bool oneWay;

  final bool newPhone;

  @override
  ConsumerState<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends ConsumerState<SyncScreen> {
  // Kept: they are needed while the screen closes.
  late final _phone = ref.read(syncPhoneProvider);
  late final _sync = ref.read(phoneSyncProvider);

  late bool _scans = widget.scans;
  var _stage = _Stage.opening;
  var _try = _Try();

  String _code = '';

  /// The hotspot steps are open over the code, which goes on working.
  bool _help = false;

  /// What was scanned last isn't one of ours.
  bool _notOurs = false;

  /// The phone's settings were opened for the camera.
  bool _inSettings = false;

  /// Which way it goes, as the other phone said it.
  bool _onlyHere = false;
  int? _triesLeft;

  /// The keys were typed here, so they are the other phone's.
  bool _tookKeys = false;
  MergeResult? _result;

  /// Why it stopped; null when this phone itself failed.
  SyncProblem? _problem;

  late final _back = AppLifecycleListener(
    onResume: () {
      if (_inSettings && _stage == _Stage.noCamera) _scan();
    },
  );

  @override
  void initState() {
    super.initState();
    _back;
    unawaited(_phone.keepScreenOn(true));
    _scans ? _stage = _Stage.scan : _show();
  }

  @override
  void dispose() {
    _back.dispose();
    _leave();
    super.dispose();
  }

  void _leave() {
    _try.end();
    unawaited(_phone.keepScreenOn(false));
  }

  void _close([Object? result]) => Navigator.of(context).pop(result);

  /// A new try: nothing is left of the last one.
  _Try _begin(_Stage stage) {
    _try.end();
    unawaited(_phone.keepScreenOn(true));
    setState(() {
      _stage = stage;
      _help = _notOurs = _inSettings = _tookKeys = false;
      _triesLeft = null;
    });
    return _try = _Try();
  }

  void _scan() {
    _begin(_Stage.scan);
    _scans = true;
  }

  Future<void> _show() {
    _scans = false;
    return _run(_begin(_Stage.opening), (t) async {
      final shown = t.shown = await _sync.show(oneWay: widget.oneWay);
      if (t.stop.isCompleted) await shown.close();
      _set(t, () {
        _code = shown.invite.toString();
        _stage = _Stage.code;
      });
      return shown.sync(
        askSecret: ({triesLeft}) => _ask(t, triesLeft),
        onStep: (step) => _step(t, step),
      );
    });
  }

  void _scanned(String text) {
    // The camera sees the same code again and again.
    if (_stage != _Stage.scan) return;
    final Invite invite;
    try {
      invite = Invite.parse(text);
    } on SyncException {
      return setState(() => _notOurs = true);
    }
    _run(
      _begin(_Stage.opening),
      (t) => _sync.join(
        invite,
        stop: t.stop.future,
        start: ({required oneWay}) => _confirm(t, oneWay),
        askSecret: ({triesLeft}) => _ask(t, triesLeft),
        onStep: (step) => _step(t, step),
      ),
    );
  }

  Future<void> _run(_Try t, Future<MergeResult?> Function(_Try t) talk) async {
    try {
      final result = await talk(t);
      if (widget.newPhone && mounted && _try == t && !t.stop.isCompleted) {
        return _close(result);
      }
      _set(t, () {
        _result = result;
        _stage = _Stage.done;
      });
    } on SyncException catch (e) {
      if (e.problem == SyncProblem.notACode && _try == t && mounted) {
        _scan();
        return setState(() => _notOurs = true);
      }
      _set(t, () {
        _problem = e.problem;
        _stage = _Stage.stopped;
      });
    } on Object catch (e) {
      // Its text could name a file: the kind is enough.
      debugPrint('The Sync failed here: ${e.runtimeType}');
      _set(t, () {
        _problem = null;
        _stage = _Stage.stopped;
      });
    }
    if (_try == t) unawaited(_phone.keepScreenOn(false));
  }

  /// Unless the user left that try.
  void _set(_Try t, VoidCallback change) {
    if (mounted && _try == t && !t.stop.isCompleted) setState(change);
  }

  void _step(_Try t, SyncStep step) {
    // At once, for [_stop].
    t.step = step;
    _set(t, () {
      if (step != SyncStep.connected) {
        _stage = _Stage.progress;
      } else if (!_scans) {
        _help = false;
        _stage = _Stage.connected;
      }
    });
  }

  Future<bool> _confirm(_Try t, bool oneWay) {
    if (t.stop.isCompleted) return Future.value(false);
    t.start = Completer();
    _set(t, () {
      _onlyHere = oneWay;
      _stage = _Stage.confirm;
    });
    return t.start!.future;
  }

  void _confirmed() {
    final t = _try;
    setState(() => t.start!.complete(true));
    // It goes on at once, or the other phone's user has to type something.
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (_stage == _Stage.confirm) _set(t, () => _stage = _Stage.connected);
    });
  }

  Future<BackupSecret?> _ask(_Try t, int? triesLeft) {
    if (t.stop.isCompleted) return Future.value();
    t.secret = Completer();
    _set(t, () {
      _help = false;
      _tookKeys = true;
      _triesLeft = triesLeft;
      _stage = _Stage.secret;
    });
    return t.secret!.future;
  }

  /// Neither phone has a Passphrase: it is made here, as for the first Backup,
  /// and kept once its Recovery Code is saved.
  Future<void> _createPassphrase() async {
    final navigator = Navigator.of(context);
    final keys = await navigator.push<BackupKeys>(
      MotionPageRoute(builder: (_) => const PassphraseScreen(forSync: true)),
    );
    if (keys == null || !mounted) return;
    final saved = await navigator.push<bool>(
      MotionPageRoute(
        builder: (_) => RecoveryCodeScreen(code: keys.recoveryCode),
      ),
    );
    if (saved != true || !mounted) return;
    final kept = await saveOrShowError(
      context,
      () => ref.read(backupProvider.notifier).saveKeys(keys),
    );
    if (kept && mounted) await _show();
  }

  Future<void> _review() async {
    await Navigator.of(context)
        .push<void>(MotionPageRoute(builder: (_) => const ConflictsScreen()));
    if (mounted) _close(true);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_help && !_saving,
    onPopInvokedWithResult: (popped, _) {
      if (popped) {
        _leave();
      } else if (_help) {
        _closeHelp();
      }
    },
    child: FadeThroughSwitcher(
      id: _help ? 'help' : _stage,
      child: switch (_stage) {
        _Stage.opening when !_scans => SyncPage(
          title: context.tr('syncCodeTitle'),
          onClose: _close,
          children: const [],
        ),
        _Stage.opening || _Stage.scan => _camera(context),
        _ when _help => _cantReach(context, onClose: _closeHelp),
        _Stage.code => _shownCode(context),
        _Stage.noCamera => _noCamera(context),
        _Stage.connected => _connected(context),
        _Stage.confirm => _question(context),
        _Stage.secret => SyncSecretView(
          triesLeft: _triesLeft,
          onSecret: _try.secret!.isCompleted
              ? null
              : (secret) => setState(() => _try.secret!.complete(secret)),
          onClose: _close,
        ),
        _Stage.progress => _progress(context),
        _Stage.done => _done(context),
        _Stage.stopped => _stopped(context),
      },
    ),
  );

  /// Too late to stop.
  bool get _saving => _stage == _Stage.progress && _try.step == SyncStep.saving;

  /// The tap may come just before the button goes.
  void _stop() {
    if (!_saving) _close();
  }

  void _closeHelp() => setState(() => _help = false);

  Widget _button(
    String label,
    VoidCallback onPressed, {
    PillKind kind = PillKind.primary,
    IconData? icon,
  }) => PillButton(
    label: context.tr(label),
    onPressed: onPressed,
    kind: kind,
    icon: icon,
  );

  Widget get _cancel => _button('cancel', _close, kind: PillKind.ghost);

  /// The way out of a Sync that stopped.
  Widget _out({PillKind kind = PillKind.ghost}) => _button(
    widget.newPhone
        ? 'backToWelcome'
        : kind == PillKind.ghost
        ? 'cancel'
        : 'ok',
    _close,
    kind: kind,
  );

  Widget get _scanButton =>
      _button('syncScan', _scan, icon: Icons.qr_code_scanner);

  Widget _shownCode(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme.bodyMedium!;
    return SyncPage(
      title: context.tr('syncCodeTitle'),
      onClose: _close,
      actions: [
        _button(
          'syncCantConnectLink',
          () => setState(() => _help = true),
          kind: PillKind.ghost,
        ),
      ],
      children: [
        const SizedBox(height: 4),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(
                  Icons.sync,
                  size: 16,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                Flexible(
                  child: Text(
                    context.tr(widget.oneWay ? 'syncOther' : 'syncBoth'),
                    style: text.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SyncCode(code: _code),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            Icon(Icons.circle, size: 8, color: theme.colorScheme.primary),
            Flexible(
              child: Text(
                context.tr('syncWaiting'),
                style: text.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(context.tr('syncCodeWhere'), style: text),
              Text(
                context.tr('syncCodeNew'),
                style: text.copyWith(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        InfoBanner(
          icon: Icons.shield_outlined,
          text: context.tr('syncCodeNote'),
        ),
      ],
    );
  }

  /// Always dark, as the picture fills the screen.
  Widget _camera(BuildContext context) => Theme(
    data: qirshTheme(Brightness.dark),
    child: Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return Scaffold(
          backgroundColor: const Color(0xFF0B0F18),
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            leading: CloseButton(onPressed: _close),
            title: Text(context.tr('syncScan')),
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (_stage == _Stage.scan)
                _phone.scanner(
                  onCode: _scanned,
                  onNoCamera: () {
                    if (mounted && _stage == _Stage.scan) {
                      setState(() => _stage = _Stage.noCamera);
                    }
                  },
                ),
              SafeArea(
                child: SingleChildScrollView(
                  // The frame darkens what is around it, too.
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    children: [
                      // 130 on the canvas's phone, less on a small one.
                      SizedBox(height: MediaQuery.heightOf(context) * .15),
                      ScanFrame(wrong: _notOurs),
                      const SizedBox(height: 36),
                      Semantics(
                        liveRegion: true,
                        child: _notOurs
                            ? _notOursNote(theme)
                            : Text(
                                context.tr(
                                  _stage == _Stage.scan
                                      ? 'syncScanHint'
                                      : 'working',
                                ),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge!.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _notOursNote(ThemeData theme) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: theme.colorScheme.error),
    ),
    child: InfoBanner(
      icon: Icons.warning_amber_rounded,
      iconColour: theme.colorScheme.error,
      text: context.tr('syncNotACode'),
    ),
  );

  Widget _noCamera(BuildContext context) => SyncPage(
    title: context.tr('syncScan'),
    onClose: _close,
    actions: [
      _button('openPhoneSettings', () {
        _inSettings = true;
        unawaited(_phone.openSettings());
      }),
      if (widget.newPhone)
        _out()
      else
        _button(
          'syncShowInstead',
          _show,
          kind: PillKind.outlined,
          icon: Icons.qr_code,
        ),
    ],
    children: [
      SyncMessage(
        icon: Icons.no_photography_outlined,
        title: context.tr('syncCameraOff'),
        body: context.tr('syncCameraOffBody'),
      ),
    ],
  );

  Widget _connected(BuildContext context) => SyncPage(
    onClose: _close,
    actions: [_cancel],
    children: [
      SyncMessage(
        icon: Icons.smartphone_outlined,
        title: context.tr('syncConnected'),
        body: context.tr('syncConnectedBody'),
      ),
    ],
  );

  Widget _question(BuildContext context) {
    final theme = Theme.of(context);
    final policy = ref.watch(conflictPolicyProvider).value;
    final started = _try.start!.isCompleted;
    final ask = widget.newPhone
        ? 'newPhoneAsk'
        : _onlyHere
        ? 'syncAskOne'
        : 'syncAskBoth';
    return SyncPage(
      onClose: _close,
      actions: [
        PillButton(
          label: context.tr(
            started
                ? 'working'
                : widget.newPhone
                ? 'newPhoneStart'
                : _onlyHere
                ? 'syncUpdateThis'
                : 'syncStart',
          ),
          onPressed: started ? null : _confirmed,
        ),
        _cancel,
      ],
      children: [
        SyncQuestion(title: context.tr(ask), body: context.tr('${ask}Body')),
        // Whatever the other phone picked, a new one has nothing to give.
        PhonePair(oneWay: _onlyHere || widget.newPhone),
        if (!widget.newPhone)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
            child: Text(
              context.tr(
                'syncPolicy',
                args: [
                  context.tr(
                    policy == ConflictPolicy.askMe ? 'askMe' : 'newerWins',
                  ),
                ],
              ),
              style: theme.textTheme.bodyMedium!.copyWith(
                fontSize: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  Widget _progress(BuildContext context) {
    final theme = Theme.of(context);
    final step = _try.step!;
    final saving = step == SyncStep.saving;
    return SyncPage(
      actions: [if (!saving) _button('syncStop', _stop, kind: PillKind.ghost)],
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 72, 8, 24),
          child: Column(
            spacing: 8,
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.tr('syncing'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall!.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
              Text(
                context.tr(saving ? 'syncAlmost' : 'syncKeepOpen'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium!.copyWith(
                  fontSize: 15,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SyncSteps(now: step, saves: _scans || !widget.oneWay),
        if (!saving) ...[
          const SizedBox(height: 16),
          InfoBanner(
            icon: Icons.shield_outlined,
            text: context.tr('syncSafeNote'),
          ),
        ],
      ],
    );
  }

  Widget _done(BuildContext context) {
    final result = _result;
    final conflicts = result?.conflicts ?? 0;
    String count(String key, int n) =>
        ref.digits(context.plural(key, n, format: NumberFormat('#,##0', 'en')));
    return SyncPage(
      actions: [
        if (conflicts > 0) _button('syncReview', _review),
        _button(
          'done',
          () => _close(true),
          kind: conflicts > 0 ? PillKind.ghost : PillKind.primary,
        ),
      ],
      children: [
        SyncMessage(
          icon: Icons.check,
          title: context.tr(result == null ? 'syncDoneOther' : 'syncDone'),
          body: result == null ? context.tr('syncDoneOtherBody') : null,
        ),
        if (result != null)
          InsetGroupedRows(
            children: [
              if (conflicts > 0)
                NavRow(
                  icon: Icons.flag_outlined,
                  iconColor: Theme.of(context).colorScheme.error,
                  title: count('syncConflicts', conflicts),
                  subtitle: context.tr('syncConflictsSub'),
                  onTap: _review,
                ),
              NavRow(
                icon: Icons.format_list_bulleted,
                iconColor: Theme.of(context).colorScheme.primary,
                title: result.changed == 0
                    ? context.tr('syncChangedNone')
                    : count('syncChanged', result.changed),
                subtitle: context.tr('syncChangedSub'),
                chevron: false,
              ),
            ],
          ),
        if (_tookKeys) ...[
          const SizedBox(height: 14),
          InfoBanner(
            icon: Icons.key_outlined,
            text: context.tr('syncSharedKeys'),
          ),
        ],
      ],
    );
  }

  Widget _stopped(BuildContext context) {
    Widget page(
      IconData icon,
      String title,
      String body,
      List<Widget> actions, {
      bool stopped = true,
    }) => SyncPage(
      onClose: _close,
      actions: actions,
      children: [
        SyncMessage(
          icon: icon,
          title: context.tr(title),
          body: context.tr(body),
          stopped: stopped,
        ),
      ],
    );
    final ok = [_out(kind: PillKind.primary)];
    final again = [_button('tryAgain', _again), _out()];
    return switch (_problem) {
      SyncProblem.cannotConnect => _cantReach(context, onClose: _close),
      SyncProblem.updateThisPhone => page(
        Icons.download_outlined,
        'syncUpdateHere',
        'syncUpdateHereBody',
        ok,
      ),
      SyncProblem.updateOtherPhone => page(
        Icons.smartphone_outlined,
        'syncUpdateThere',
        'syncUpdateThereBody',
        ok,
      ),
      SyncProblem.noPassphrase when _scans => page(
        Icons.key_outlined,
        'syncNoPassphraseOther',
        'syncNoPassphraseOtherBody',
        [_scanButton, _out()],
        stopped: false,
      ),
      SyncProblem.noPassphrase => page(
        Icons.key_outlined,
        'syncNoPassphrase',
        'syncNoPassphraseBody',
        [_button('syncCreatePassphrase', _createPassphrase), _cancel],
        stopped: false,
      ),
      SyncProblem.wrongSecret => page(
        Icons.lock_outline,
        'syncTooMany',
        'syncTooManyBody',
        [
          if (_scans)
            _scanButton
          else
            _button('syncShow', _show, icon: Icons.qr_code),
          _out(),
        ],
      ),
      SyncProblem.lost => page(
        Icons.link_off,
        'syncLost',
        'syncLostBody',
        again,
      ),
      SyncProblem.lostLate => page(
        Icons.link_off,
        'syncLost',
        'syncLostLate',
        again,
      ),
      null => page(
        Icons.warning_amber_rounded,
        'syncDamaged',
        _try.step == SyncStep.saving ? 'syncFailedLateBody' : 'syncFailedBody',
        again,
      ),
      _ => page(
        Icons.warning_amber_rounded,
        'syncDamaged',
        'syncDamagedBody',
        again,
      ),
    };
  }

  void _again() => _scans ? _scan() : _show();

  Widget _cantReach(BuildContext context, {required VoidCallback onClose}) =>
      SyncPage(
        onClose: onClose,
        actions: [
          _button('tryAgain', _again),
          if (widget.newPhone)
            _out()
          else
            _button('cancel', onClose, kind: PillKind.ghost),
        ],
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    context.tr('syncCantReach'),
                    style: Theme.of(context).textTheme.headlineSmall!
                        .copyWith(fontSize: 24, fontWeight: FontWeight.w300),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr('syncCantReachBody'),
                  style: Theme.of(context).textTheme.bodyMedium!
                      .copyWith(fontSize: 15),
                ),
                for (var i = 1; i <= 3; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: GuideStep(
                      number: i,
                      title: context.tr('syncHotspot$i'),
                      hint: context.tr('syncHotspot${i}Sub'),
                    ),
                  ),
              ],
            ),
          ),
          InsetGroupedRows(
            children: [
              // iOS doesn't tell an app that it refused, so it can only be
              // offered. It never asks the phone that shows the code.
              if (_scans && Theme.of(context).platform == TargetPlatform.iOS)
                NavRow(
                  key: const Key('syncLocalNetwork'),
                  icon: Icons.wifi,
                  title: context.tr('syncLocalOff'),
                  subtitle: context.tr('openPhoneSettings'),
                  onTap: _phone.openSettings,
                ),
              // Importing one comes after Onboarding.
              if (!widget.newPhone)
                NavRow(
                  key: const Key('syncUseBackup'),
                  icon: Icons.insert_drive_file_outlined,
                  title: context.tr('syncUseBackup'),
                  subtitle: context.tr('syncUseBackupSub'),
                  onTap: () => _close(true),
                ),
            ],
          ),
        ],
      );
}
