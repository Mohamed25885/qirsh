import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/day_field.dart';
import '../../core/widgets/person.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/snackbars.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../../domain/receipt_reading.dart';
import '../entries/edit_entry_screen.dart';
import '../entries/entries_feed.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../entries/foreign_spend.dart';
import '../entries/rate_dialog.dart';
import '../installments/installments_providers.dart';
import 'import_listener.dart';
import 'inbox_providers.dart';
import '../reading/reading_card.dart';
import '../reading/reading_queue.dart';
import '../reminders/reminder_permission.dart';
import 'real_amount_dialog.dart';
import 'review_card.dart';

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
    final reviews = ref.watch(reviewItemsProvider).value ?? [];
    final reading = ref.watch(readingJobsProvider).value ?? [];
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final muted = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final duplicates = ref.watch(duplicatesProvider);
    final paybacks = [
      for (final e in items)
        if (e.isPayback) e,
    ];
    final others = [
      for (final e in items)
        if (!e.isPayback) e,
    ];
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
                (i, tr) => i.importText(clip?.text ?? '', tr),
              );
            },
          ),
        ],
      ),
      body: items.isEmpty && reviews.isEmpty && reading.isEmpty || home == null
          ? emptyNote(context, 'inboxEmpty')
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (reading.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SectionCaption(context.tr('reading.caption')),
                  ),
                  if (reading.any((j) => j.state == ReadingState.waiting))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Text(context.tr('reading.note'), style: muted),
                    ),
                  for (final j in reading) ReadingCard(j, key: ValueKey(j.id)),
                ],
                if (reviews.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SectionCaption(context.tr('toCheck')),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Text(context.tr('reviewNote'), style: muted),
                  ),
                  for (final r in reviews) ReviewCard(r, key: ValueKey(r.id)),
                ],
                if (paybacks.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SectionCaption(context.tr('paybacks')),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Text(context.tr('paybacksNote'), style: muted),
                  ),
                  for (final e in paybacks) PendingCard(e, home),
                ],
                if (others.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      paybacks.isEmpty && reviews.isEmpty && reading.isEmpty
                          ? 4
                          : 20,
                      20,
                      16,
                    ),
                    child: Text(context.tr('inboxNote'), style: muted),
                  ),
                for (final e in others)
                  PendingCard(e, home, duplicateOf: duplicates[e.id]),
                if (duplicates.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                    child: Text(context.tr('duplicateNote'), style: muted),
                  ),
              ],
            ),
    );
  }
}

/// One Pending Entry: the row, which opens it, and then its actions.
class PendingCard extends StatelessWidget {
  const PendingCard(this.entry, this.home, {this.duplicateOf, super.key});

  final EntryItem entry;
  final String home;

  /// The Entry it looks like a second copy of (ADR 0060).
  final EntryItem? duplicateOf;

  @override
  Widget build(BuildContext context) => Padding(
    // The same 20 inset as the note above; a radius-28 card.
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => Navigator.of(context).push(
              MotionPageRoute<void>(
                builder: (_) => EditEntryScreen(entry: entry),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: entry.isPayback
                  ? _PaybackRow(entry, home)
                  : _PendingRow(entry, home),
            ),
          ),
          if (duplicateOf case final other?)
            _DuplicateFlag(entry, other)
          else
            _Actions(entry, home, key: ValueKey(entry.id)),
        ],
      ),
    ),
  );
}

/// "Looks like a duplicate · of Carrefour, EGP 640.00, 18:40", with Drop and
/// Keep both in place of the card's own actions (canvas `InboxDuplicate`).
class _DuplicateFlag extends ConsumerWidget {
  const _DuplicateFlag(this.entry, this.other);

  final EntryItem entry;
  final EntryItem other;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final day = other.paidDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 20, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Icon(
                Icons.copy_outlined,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: context.tr('looksDuplicate'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const TextSpan(text: ' · '),
                      TextSpan(
                        text: context.tr(
                          'duplicateOf',
                          args: [
                            isolate(other.title),
                            isolate(
                              moneyLine(
                                other.paid,
                                locale,
                                arabicIndic: ref.arabicIndic,
                                marks: ref.marks,
                              ),
                            ),
                            [
                              formatDay(
                                DateTime(day.year, day.month, day.day),
                                locale,
                                arabicIndicDigits: ref.arabicIndic,
                              ),
                              if (other.localTime case final time?)
                                isolate(ref.digits(time.clock)),
                            ].join(' '),
                          ],
                        ),
                      ),
                    ],
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              TextButton(
                key: const Key('dropDuplicate'),
                onPressed: () => saveOrShowError(
                  context,
                  () => ref.read(entriesRepositoryProvider).discard(entry.id),
                ),
                child: Text(context.tr('drop')),
              ),
              TextButton(
                key: const Key('keepBoth'),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.onSurfaceVariant,
                ),
                onPressed: () => saveOrShowError(
                  context,
                  () => keepBoth(ref, entry, other),
                ),
                child: Text(context.tr('keepBoth')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Omar · EGP 146.00 · Cash", over the bill and its day (canvas
/// `InboxPaybacks`).
class _PaybackRow extends ConsumerWidget {
  const _PaybackRow(this.entry, this.home);

  final EntryItem entry;
  final String home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final person = entry.person!;
    final account = (ref.watch(balancesProvider).value ?? [])
        .where((b) => b.account.id == entry.legs.single.accountId)
        .firstOrNull
        ?.account;
    String say(Money m) => isolate(
      moneyLine(m, locale, arabicIndic: ref.arabicIndic, marks: ref.marks),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        spacing: 14,
        children: [
          PersonAvatar(id: person.id, name: person.name),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: isolate(person.name),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(
                        text: [
                          '',
                          say(entry.amount),
                          if (account != null)
                            isolate(accountPickerName(context, account)),
                        ].join(' · '),
                      ),
                    ],
                  ),
                  style: theme.textTheme.bodyLarge,
                ),
                Text(
                  [
                    isolate(entry.title),
                    formatDay(
                      DateTime(entry.paidDate.year, entry.paidDate.month, entry.paidDate.day),
                      locale,
                      arabicIndicDigits: ref.arabicIndic,
                    ),
                    // The bill was in another currency than the Account.
                    if (entry.original case final paid?) say(paid),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall!.copyWith(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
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
    final categories = ref.watch(categoriesProvider).value ?? [];
    final category = categoryById(categories, entry.categoryId);
    // "Projected" sits under the amount, where it belongs.
    return EntryRow(
      category: category?.builtIn,
      style: category?.look,
      title: entry.title,
      subtitle: entrySubtitle(
        context,
        entry,
        categories,
        ref.watch(tagsProvider).value ?? [],
      ),
      amount: shown.amount,
      original: shown.original,
      note: context.tr(entry.estimated ? 'projectedEstimated' : 'projected'),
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
  bool _saving = false;
  final _foreign = ForeignSpend();

  @override
  void dispose() {
    _foreign.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_Actions old) {
    super.didUpdateWidget(old);
    // Its day was edited: what was picked here was for the old one.
    if (old.entry.paidDate != _entry.paidDate) {
      _picked = null;
      _typedRate = null;
    }
  }

  EntryItem get _entry => widget.entry;

  /// The day a plan's charge was paid, when the user picked another than its
  /// due date (ADR 0050).
  CalendarDay? _picked;
  /// A Payback counts from the day its money came: today.
  CalendarDay get _paidOn =>
      _picked ??
      (_entry.isPayback
          ? CalendarDay.of(ref.read(clockProvider)())
          : _entry.paidDate);

  /// A foreign Entry with no Day's Rate (it was imported offline): Confirm
  /// needs one, as every other screen does (ADR 0017, ADR 0022).
  /// Paid on another day, it needs that day's.
  bool get _needsRate =>
      (_entry.dayRate == null ||
          !_entry.isPayback && _paidOn != _entry.paidDate) &&
      _entry.amount.currency != widget.home;

  DayRateKey get _rateKey =>
      (from: _entry.amount.currency, to: widget.home, day: _paidOn);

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
    if (_saving) return;
    _saving = true;
    try {
      await _confirmOnce();
    } finally {
      _saving = false;
    }
  }

  Future<void> _confirmOnce() async {
    // Money that comes in has no fee of ours.
    final charged = _entry.original == null || _entry.isPayback
        ? null
        : _entry.amount.currency;
    if (charged != null && !_foreign.feeValid(ref, charged)) return;
    final feeTitle = context.tr('foreignFee');
    // An estimate is confirmed only with the real amount (ADR 0023).
    Money? real;
    if (_entry.estimated) {
      real = await askRealAmount(context, _entry.amount, ref.marksNow);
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
            paidDate: _entry.isPayback ? _paidOn : _picked,
            amount: real,
            fee: charged == null ? null : _foreign.feeAmount(ref, charged),
            feeTitle: feeTitle,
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
    final plan = ref.watch(
      planPaidByProvider((
        entryId: _entry.id,
        planId: _entry.installmentPlanId,
      )),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plan != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: DayField(
              key: const Key('paidOn'),
              caption: context.tr('paidOn'),
              day: _paidOn,
              first: plan.start,
              last: CalendarDay.of(ref.read(clockProvider)()),
              onPicked: (day) => setState(() {
                _picked = day;
                // A typed rate was for another day.
                _typedRate = null;
              }),
            ),
          ),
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
        // Paid in another currency than the Account's (ADR 0025).
        if (_entry.original != null && !_entry.isPayback)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: ForeignFeeField(
              spend: _foreign,
              currency: _entry.amount.currency,
              onChanged: () => setState(() {}),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              // It stays here; one that will never come is deleted from its
              // own screen.
              if (_entry.isPayback)
                TextButton(
                  key: const Key('notYet'),
                  onPressed: () => showInfoSnackbar(
                    ScaffoldMessenger.of(context),
                    context.tr('notYetNote', args: [_entry.person!.name]),
                  ),
                  child: Text(context.tr('notYet')),
                )
              else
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
              PillButton(
                key: const Key('confirmPending'),
                label: context.tr('confirm'),
                compact: true,
                onPressed: _confirm,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
