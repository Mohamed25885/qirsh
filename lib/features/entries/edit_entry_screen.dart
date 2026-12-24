import 'package:drift/drift.dart' show Value;
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/number_marks.dart';
import '../../core/format_money.dart';
import '../../core/motion/motion.dart';
import '../../core/save_or_show_error.dart';
import '../../core/time_zones.dart';
import '../../core/widgets/account_field_row.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart' show Account;
import '../../data/providers.dart';
import '../../domain/bill_split.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/coverage.dart';
import '../../domain/entry.dart';
import '../../domain/entry_item.dart';
import '../../domain/rate.dart';
import '../../domain/receipt_rules.dart';
import '../installments/installments_providers.dart';
import '../reading/read_from_note.dart';
import '../trips/trip_rows.dart';
import '../trips/trips_providers.dart';
import 'category_display.dart';
import 'coverage_tile.dart';
import 'debit_card_chips.dart';
import 'entries_providers.dart';
import 'entry_undo.dart';
import 'foreign_spend.dart';
import 'local_time_row.dart';
import 'rate_dialog.dart';
import '../split/split_screen.dart';
import 'tags_section.dart';
import 'title_fields.dart';

/// Edits one Entry: its amount, Category, Account, Paid Date and Tags, and,
/// for an Entry in a foreign currency, its Day's Rate, which stays as it was
/// unless the user types another (ADR 0004, ADR 0019). What an Entry's type
/// can't change is not shown. Deleting offers Undo.
class EditEntryScreen extends ConsumerStatefulWidget {
  const EditEntryScreen({super.key, required this.entry});

  final EntryItem entry;

  @override
  ConsumerState<EditEntryScreen> createState() => _EditEntryScreenState();
}

class _EditEntryScreenState extends ConsumerState<EditEntryScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = HeroAmountController();
  late final _title = TextEditingController(text: widget.entry.title);
  late final _description = TextEditingController(
    text: widget.entry.description ?? '',
  );
  late String? _categoryId = widget.entry.categoryId;
  late String? _accountId = widget.entry.legs.first.accountId;
  late String? _debitCardId = widget.entry.debitCardId;
  late Set<String> _tagIds = {...widget.entry.tagIds};
  late LocalMoment _moment = LocalMoment(
    widget.entry.paidDate,
    widget.entry.localTime,
  );
  late Coverage? _coverage = widget.entry.coverage;
  late String? _tripId = widget.entry.tripId;
  late bool _oneOff = widget.entry.oneOff;
  Rate? _typedRate;
  final _foreign = ForeignSpend();
  bool _saving = false;

  EntryItem get _entry => widget.entry;
  bool get _exchange => _entry.type == EntryType.exchange;
  bool get _singleLeg =>
      _entry.legs.length == 1 &&
      (_entry.person != null || const [
        EntryType.expense,
        EntryType.income,
        EntryType.refund,
        EntryType.installment,
      ].contains(_entry.type));
  bool get _expense => _entry.type == EntryType.expense;

  /// What the Entry was paid in, and from which Account once the user says it
  /// was another currency than the one read.
  late String _currency = widget.entry.paid.currency;
  Account? _payer;

  /// An import may have read the wrong currency; nothing counts yet.
  bool get _canRepay =>
      _expense &&
      _singleLeg &&
      _entry.pending &&
      _entry.person == null;
  bool get _hasCategory =>
      _entry.type == EntryType.expense ||
      (_entry.type == EntryType.refund && _entry.refundOfEntryId == null);

  @override
  void initState() {
    super.initState();
    _amount.text = ref.amountText(_entry.paid);
  }

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    _description.dispose();
    _foreign.dispose();
    super.dispose();
  }

  /// The conversion a converted Entry kept (ADR 0025); null for any other.
  /// Its rate stays when the Paid Date changes, as a Day's Rate does.
  DayRateKey? get _foreignKey => _payer != null
      ? _payer!.currency == _currency
            ? null
            : (from: _currency, to: _payer!.currency, day: _moment.day)
      : _entry.original == null
      ? null
      : (
          from: _entry.original!.currency,
          to: _entry.amount.currency,
          day: _entry.paidDate,
        );

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final drafts = ref.read(billDraftRepositoryProvider);
    final currency = _currency;
    final payer = _payer;
    final typedAmount = _exchange
        ? null
        : ref.parseMoney(_amount.text, currency);
    final rate = _typedRate;
    // Only a change the user made is sent: the cards may not have loaded.
    // Another currency forgets the card, so a picked one is said again.
    final card = _expense && (payer != null || _debitCardId != _entry.debitCardId)
        ? Value(_debitCardId)
        : const Value<String?>.absent();
    final saved = await saveOrShowError(
      context,
      () async {
        final entries = ref.read(entriesRepositoryProvider);
        Future<void> update() => entries.update(
            _entry.id,
            title: _title.text,
            // An empty text removes the Description.
            description: _description.text,
            // The same amount is not a change: it isn't converted again.
            amount: payer != null || typedAmount == _entry.paid
                ? null
                : typedAmount,
            conversion: payer != null || _foreignKey == null
                ? null
                : _foreign.typed(_foreignKey!),
            accountId: _singleLeg && payer == null ? _accountId : null,
            categoryId: _hasCategory ? _categoryId : null,
            paidDate: _moment.day,
            localTime: _moment.time,
            tagIds: _tagIds,
            // Only a change is sent, so an old Trip isn't checked again.
            trip: _tripId == _entry.tripId
                ? const Value.absent()
                : Value(_tripId),
            oneOff: _tripId == _entry.tripId && _oneOff == _entry.oneOff
                ? null
                : _tripId != null && _oneOff,
            coverage: _coverage,
            clearCoverage:
                _entry.type == EntryType.expense && _coverage == null,
            debitCard: card,
            dayRate: rate == null || payer != null
                ? null
                : DayRate(rate, _entry.dayRate!.to, RateKind.manual),
          );
        await (payer == null
            ? update()
            : entries.repay(
                _entry.id,
                amount: typedAmount!,
                accountId: payer.id,
                paidDate: _moment.day,
                conversion: _foreignKey == null
                    ? null
                    : _foreign.typed(_foreignKey!),
                then: update,
              ));
      },
    );
    // Its bill is kept as it is: an unfinished split of it is over.
    if (saved && _splitFrom != null) await drafts.discard();
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  /// What the split was opened with last.
  String? _splitFrom;

  /// Splits the bill of a receipt that waits to be checked, its items as the
  /// dishes (ADR 0034). Saving the split discards the Entry.
  Future<void> _splitBill() async {
    if (_saving) return;
    setState(() => _saving = true);
    final currency = _currency;
    final title = _title.text.trim();
    final paid = ref.parseMoney(_amount.text, currency)?.minorUnits ?? 0;
    final from = formSplit(
      BillSplit.start(currency: currency, day: _moment.day).copyWith(
        title: title,
        account: () => _accountId,
        category: _categoryId,
        description: _description.text,
        tags: _tagIds,
        trip: _tripId ?? '',
        source: _entry.id,
      ),
      paid,
      name: title.isEmpty ? context.tr('sharedBill') : title,
      rest: context.tr('splitRest'),
    );
    final saved = await openFormSplit(context, ref, from, before: _splitFrom);
    if (!mounted) return;
    if (saved == true) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      if (saved != null) _splitFrom = from.toJson();
    });
  }

  /// Deletes the Entry and offers Undo on the screen underneath.
  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final repo = ref.read(entriesRepositoryProvider);
    final id = _entry.id;
    final done = context.tr('entryDeleted');
    final undo = context.tr('undo');
    final wait = Motion.duration(context, Motion.medium);
    final route = ModalRoute.of(context);
    if (!await saveOrShowError(context, () => repo.delete(id))) return;
    navigator.pop();
    // The row slides out under the closing screen, and its space closes after
    // it (docs/design/theme.md): Undo comes once both are done.
    await route?.completed;
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    showEntryDeleted(
      messenger,
      repo,
      id,
      done: done,
      undo: undo,
    );
  }

  Future<void> _addCategory() async {
    final id = await addCategoryDialog(context, ref);
    if (id != null && mounted) setState(() => _categoryId = id);
  }

  Future<void> _typeRate() async {
    final rate = await showRateDialog(
      context,
      currency: _entry.amount.currency,
      home: _entry.dayRate!.to,
    );
    if (rate != null) setState(() => _typedRate = rate);
  }

  /// Says the Entry was paid in another currency. As on Add Expense, cash
  /// comes from that currency's Cash Wallet, and any other Account stays and
  /// is converted (ADR 0025).
  Future<void> _pickCurrency(List<AccountBalance> accounts) async {
    final code = await showCurrencySheet(context, selected: _currency);
    if (code == null || code == _currency || !mounted) return;
    if (code == _entry.paid.currency) {
      return setState(() {
        _currency = code;
        _payer = null;
        _accountId = _entry.legs.first.accountId;
        _debitCardId = _entry.debitCardId;
      });
    }
    final from = accounts
        .where((b) => b.account.id == _accountId)
        .firstOrNull
        ?.account;
    final payer = from == null || from.type == AccountType.cashWallet
        ? await ref.read(accountsRepositoryProvider).pendingCashWallet(code)
        : from;
    if (!mounted) return;
    setState(() {
      _currency = code;
      if (payer.id != _accountId) _debitCardId = null;
      _payer = payer;
      _accountId = payer.id;
    });
  }

  /// Opens the AccountSheet for an Entry paid from one Account. Only
  /// Accounts in the Entry's currency can be picked; the others are dimmed.
  Future<void> _pickAccount(
    List<AccountBalance> accounts,
    String currency,
  ) async {
    final entries = [
      for (final b in _entry.isPayback ? paybackAccounts(accounts) : accounts)
        AccountSheetEntry(
          account: b.account,
          balance: b.balance,
          enabled: _payer == null
              ? b.account.currency == currency
              : !b.account.type.onlyMoves &&
                    (b.account.type != AccountType.cashWallet ||
                        b.account.currency == _currency),
        ),
    ];
    final picked = await showAccountSheet(
      context,
      entries: entries,
      selectedId: _accountId,
    );
    if (picked == null || picked.isEmpty || picked == _accountId) return;
    if (!mounted) return;
    setState(() {
      _debitCardId = null;
      _accountId = picked;
      if (_payer != null) {
        _payer = accounts.firstWhere((b) => b.account.id == picked).account;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(tripsProvider).value ?? [];
    // Its photo is there until it is confirmed.
    final receipt = ref.watch(receiptPhotoProvider(_entry.id)).value != null;
    final plan = ref.watch(
      planPaidByProvider((
        entryId: _entry.id,
        planId: _entry.installmentPlanId,
      )),
    );
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final currency = _entry.amount.currency;
    final categories = ref.watch(categoriesProvider).value ?? [];
    final accounts = ref.watch(balancesProvider).value ?? [];
    final chosen = accounts
        .where((b) => b.account.id == _accountId)
        .firstOrNull;
    // A Cash Wallet that is made on saving isn't among them yet.
    final account = chosen?.account ?? _payer;
    final stored = _entry.dayRate;
    final rate = _typedRate ?? stored?.rate;
    final kind = _typedRate != null ? RateKind.manual : stored?.kind;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('editEntry')),
        actions: [DeleteBinButton(onPressed: _delete)],
      ),
      body: Form(
        key: _form,
        child: Column(
          children: [
            Expanded(
              // It fades out above the pinned Save.
              child: BottomFade(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ReadFromNote(_entry.id, text: context.tr('scan.check')),
                      SectionCaption(context.tr('kind.${_entry.type.name}')),
                      if (_exchange) ...[
                        // Both amounts stay as they were: the rate they imply
                        // is what the Exchange is.
                        Wrap(
                          spacing: 12,
                          children: [
                            for (final l in _entry.legs)
                              MoneyText(
                                l.amount.minorUnits < 0 ? -l.amount : l.amount,
                                style: theme.textTheme.titleLarge,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.tr('exchangeEditNote'),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ] else
                        HeroAmountField(
                          key: const Key('amount'),
                          controller: _amount,
                          currency: _currency,
                          currencyKey: const Key('currencyPill'),
                          onCurrency: _canRepay && plan == null
                              ? () => _pickCurrency(accounts)
                              : null,
                          onChanged: (_) => setState(() {}),
                        ),
                      if (_foreignKey != null && account != null)
                        ForeignSpendCard(
                          spend: _foreign,
                          amount: ref.parseMoney(
                            _amount.text,
                            _currency,
                          ),
                          rateKey: _foreignKey!,
                          account: account,
                          stored: _payer == null ? _entry.originalRate : null,
                          // Asked for on saving, or on confirming a Pending
                          // one: it is an Entry of its own.
                          showFee: false,
                          onChanged: () => setState(() {}),
                        ),
                      TitleFields(title: _title, description: _description),
                      if (_hasCategory) ...[
                        SectionCaption(context.tr('category')),
                        CategoryGrid(
                          categories: [
                            for (final c in categories)
                              categoryChoice(context, c),
                          ],
                          selected: _categoryId,
                          onSelected: (id) => setState(() => _categoryId = id),
                          onAdd: _addCategory,
                        ),
                      ],
                      if (_singleLeg) ...[
                        if (account != null)
                          AccountFieldRow(
                            key: const Key('accountField'),
                            caption: context.tr('account'),
                            icon: accountIcon(account.type),
                            name: accountPickerName(context, account),
                            balance: chosen?.balance,
                            owed: account.type.owesBelowZero,
                            warn:
                                chosen != null &&
                                account.type.warnsBelowZero(chosen.balance),
                            onTap: () => _pickAccount(accounts, currency),
                          )
                        else
                          AccountFieldRow(
                            key: const Key('accountField'),
                            caption: context.tr('account'),
                            icon: Icons.account_balance_outlined,
                            name: context.tr('chooseAccount'),
                            onTap: () => _pickAccount(accounts, currency),
                          ),
                        if (_expense && _accountId != null)
                          DebitCardChips(
                            accountId: _accountId!,
                            selectedId: _debitCardId,
                            onChanged: (id) =>
                                setState(() => _debitCardId = id),
                          ),
                      ],
                      SectionCaption(context.tr('details')),
                      InsetGroupedRows(
                        children: [
                          // Paid in the Default Currency: the card has the
                          // one rate there is.
                          if (_payer == null &&
                              stored != null &&
                              rate != null &&
                              _entry.original?.currency != stored.to)
                            NavRow(
                              key: const Key('dayRate'),
                              title: context.tr('dayRate'),
                              subtitleWidget: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rateLine(
                                      currency,
                                      rate,
                                      stored.to,
                                      digits: ref.digits,
                                    ),
                                  ),
                                  if (kind == RateKind.stale)
                                    Text(context.tr('rateStale'), style: muted),
                                  if (kind == RateKind.manual)
                                    Text(context.tr('rateTyped'), style: muted),
                                ],
                              ),
                              onTap: _typeRate,
                            ),
                          if (_entry.type == EntryType.expense)
                            CoverageTile(
                              coverage: _coverage,
                              paidDate: _moment.day,
                              defaultUnit: categoryById(
                                categories,
                                _categoryId,
                              ).defaultCoverageUnit,
                              onChanged: (c) => setState(() => _coverage = c),
                            ),
                          // A Payback gets its day when it is confirmed.
                          if (!_entry.isPayback || !_entry.pending)
                          LocalTimeRow(
                            moment: _moment,
                            // A plan's payment keeps the days Paid on has
                            // (ADR 0050).
                            first: plan?.start,
                            last: plan == null
                                ? null
                                : CalendarDay.of(ref.read(clockProvider)()),
                            onChanged: (m) => setState(() => _moment = m),
                          ),
                          ...tripRows(
                            context,
                            trips: trips,
                            tripId: _tripId,
                            onTrip: (id) => setState(() => _tripId = id),
                            oneOff: _oneOff,
                            onOneOff: _expense && canBeOneOff(trips, _tripId, _moment.day)
                                ? (on) => setState(() => _oneOff = on)
                                : null,
                          ),
                        ],
                      ),
                      TagsSection(
                        selected: _tagIds,
                        category: _hasCategory
                            ? categoryById(categories, _categoryId)
                            : null,
                        onChanged: (ids) => setState(() => _tagIds = ids),
                      ),
                      const SizedBox(height: kBottomFade + 16),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  spacing: 10,
                  children: [
                    if (receipt)
                      Expanded(
                        child: PillButton(
                          key: const Key('splitThisBill'),
                          kind: PillKind.outlined,
                          label: context.tr('splitThisBill'),
                          onPressed: _saving ? null : _splitBill,
                        ),
                      ),
                    Expanded(
                      child: PillButton(
                        label: context.tr('save'),
                        onPressed: _saving ? null : _save,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
