import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/save_or_show_error.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/entry_item.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../entries/edit_entry_screen.dart';
import '../entries/entries_feed.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../entries/rate_dialog.dart';
import 'import_listener.dart';
import 'inbox_providers.dart';
import '../reminders/reminder_permission.dart';
import 'real_amount_dialog.dart';

/// Pending Entries waiting for the user (ADR 0022): each shows the amount it
/// would be, marked projected, and can be confirmed, edited (tap) or
/// discarded. Paste adds one from the clipboard. Nothing here confirms or
/// expires by itself.
class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  @override
  void initState() {
    super.initState();
    // Opening the Inbox with Pending Entries in it is when the Inbox
    // Reminder first matters (ADR 0024).
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _askIfWaiting(ref.read(pendingEntriesProvider).value),
    );
  }

  void _askIfWaiting(List<EntryItem>? items) {
    if (mounted && items != null && items.isNotEmpty) {
      askToRemindOnce(context, ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pendingEntriesProvider, (_, next) => _askIfWaiting(next.value));
    final items = ref.watch(pendingEntriesProvider).value ?? [];
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final muted = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('inbox')),
        actions: [
          IconButton(
            key: const Key('pasteIntoInbox'),
            tooltip: context.tr('paste'),
            icon: const Icon(Icons.content_paste),
            onPressed: () async {
              final clip = await Clipboard.getData(Clipboard.kTextPlain);
              if (!context.mounted) return;
              await importAndReport(
                context,
                ref,
                (i) => i.importText(clip?.text ?? ''),
              );
            },
          ),
        ],
      ),
      body: items.isEmpty || home == null
          ? emptyNote(context, 'inboxEmpty')
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Text(context.tr('inboxNote'), style: muted),
                ),
                // One card per Pending Entry: the row, then its actions.
                for (final e in items)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => EditEntryScreen(entry: e),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: _PendingRow(e, home),
                            ),
                          ),
                          _Actions(e, home, key: ValueKey(e.id)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PendingRow extends ConsumerWidget {
  const _PendingRow(this.entry, this.home);

  final EntryItem entry;
  final String home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = entry.shownIn(home);
    final category = categoryById(
      ref.watch(categoriesProvider).value ?? [],
      entry.categoryId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EntryRow(
          category: category?.builtIn,
          title: entryTitle(context, entry, ref),
          amount: shown.amount,
          original: shown.original,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 76, end: 20),
          child: Text(
            context.tr(entry.estimated ? 'projectedEstimated' : 'projected'),
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _Actions extends ConsumerStatefulWidget {
  const _Actions(this.entry, this.home, {super.key});

  final EntryItem entry;
  final String home;

  @override
  ConsumerState<_Actions> createState() => _ActionsState();
}

class _ActionsState extends ConsumerState<_Actions> {
  /// A rate the user typed, for an Entry that has none yet.
  Rate? _typedRate;
  bool _rateError = false;

  EntryItem get _entry => widget.entry;

  /// A foreign Entry with no Day's Rate (it was imported offline): Confirm
  /// needs one, as every other screen does (ADR 0017, ADR 0022).
  bool get _needsRate =>
      _entry.dayRate == null && _entry.amount.currency != widget.home;

  DayRateKey get _rateKey =>
      (from: _entry.amount.currency, to: widget.home, day: _entry.paidDate);

  Future<void> _typeRate() async {
    final rate = await showRateDialog(
      context,
      currency: _entry.amount.currency,
      home: widget.home,
    );
    if (rate != null) {
      setState(() {
        _typedRate = rate;
        _rateError = false;
      });
    }
  }

  Future<void> _confirm() async {
    // An estimate is confirmed only with the real amount (ADR 0023).
    Money? real;
    if (_entry.estimated) {
      real = await askRealAmount(context, _entry.amount);
      if (real == null || !mounted) return;
    }
    final typed = _typedRate;
    if (_needsRate &&
        typed == null &&
        ref.read(dayRateProvider(_rateKey)).value == null) {
      setState(() => _rateError = true);
      return;
    }
    await saveOrShowError(
      context,
      () => ref
          .read(entriesRepositoryProvider)
          .confirm(
            _entry.id,
            amount: real,
            dayRate: typed == null
                ? null
                : DayRate(typed, widget.home, RateKind.manual),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lookup = _needsRate ? ref.watch(dayRateProvider(_rateKey)) : null;
    final typed = _typedRate;
    final shown = typed != null
        ? DayRate(typed, widget.home, RateKind.manual)
        : lookup?.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_needsRate) ...[
          if (_rateError && shown == null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 4),
              child: Text(
                context.tr('rateRequired'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          DayRateTile(
            currency: _entry.amount.currency,
            home: widget.home,
            loading: lookup!.isLoading && typed == null,
            amount: _entry.amount,
            rate: shown,
            onTap: _typeRate,
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              TextButton(
                key: const Key('discardPending'),
                onPressed: () => saveOrShowError(
                  context,
                  () => ref.read(entriesRepositoryProvider).discard(_entry.id),
                ),
                child: Text(context.tr('discard')),
              ),
              // A compact pill: the theme's full-width one is for a screen's
              // single main action.
              FilledButton.tonal(
                key: const Key('confirmPending'),
                style: FilledButton.styleFrom(minimumSize: const Size(96, 40)),
                onPressed: _confirm,
                child: Text(context.tr('confirm')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
