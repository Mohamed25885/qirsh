import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/currency_names.dart';
import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/default_title.dart';
import '../../domain/entry.dart';
import '../../domain/goal.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../entries/entries_providers.dart';
import '../entries/rate_dialog.dart';
import 'account_display.dart';
import 'account_type_screen.dart';

/// The New / Edit Cash Wallet sheet (ADR 0036). Returns true when the wallet
/// was saved or deleted.
Future<bool> showCashWalletSheet(BuildContext context, {Account? wallet}) async {
  final done = await showQirshSheet<bool>(
    context,
    title: context.tr(wallet == null ? 'newCashWallet' : 'editCashWallet'),
    builder: (_) => CashWalletSheet(wallet: wallet),
  );
  return done ?? false;
}

enum DeleteWalletOutcome { deleted, addAccount, cancelled }

class CashWalletSheet extends ConsumerStatefulWidget {
  const CashWalletSheet({super.key, this.wallet});

  /// The wallet to edit; null adds one.
  final Account? wallet;

  @override
  ConsumerState<CashWalletSheet> createState() => _CashWalletSheetState();
}

class _CashWalletSheetState extends ConsumerState<CashWalletSheet> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.wallet?.name ?? '');
  final _opening = TextEditingController();
  late String _currency =
      widget.wallet?.currency ??
      ref.read(settingsProvider).value?.defaultCurrency ??
      'EGP';
  late bool _makeDefault = widget.wallet?.isDefault ?? false;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _opening.dispose();
    super.dispose();
  }

  Future<void> _pickCurrency() async {
    final code = await showCurrencySheet(context, selected: _currency);
    if (code == null || !mounted) return;
    setState(() {
      _currency = code;
      _makeDefault = false;
    });
  }

  Future<void> _save({required bool needsTitle}) async {
    if (_saving || needsTitle || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(accountsRepositoryProvider);
    final opening = _opening.text.trim().isEmpty
        ? null
        : ref.parseMoney(_opening.text, _currency);
    final wallet = widget.wallet;
    final saved = await saveOrShowError(context, () async {
      if (wallet == null) {
        await repo.createCashWallet(
          currency: _currency,
          title: _title.text,
          makeDefault: _makeDefault,
          openingBalance: opening,
        );
      } else {
        await repo.updateCashWallet(
          wallet.id,
          title: _title.text,
          makeDefault: _makeDefault,
        );
      }
    });
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _delete(Account wallet) async {
    final balances = ref.read(balancesProvider).value ?? [];
    final balance =
        balances
            .where((b) => b.account.id == wallet.id)
            .firstOrNull
            ?.balance ??
        Money(0, wallet.currency);
    final name = accountName(context, wallet);
    if (balance.minorUnits == 0) {
      final ok = await showConfirmSheet(
        context,
        title: context.tr('deleteWalletTitle', args: [name]),
        message: context.tr('walletEmptyNote'),
        confirmLabel: context.tr('delete'),
        cancelLabel: context.tr('cancel'),
      );
      if (!ok || !mounted) return;
      final deleted = await saveOrShowError(
        context,
        () => ref.read(accountsRepositoryProvider).deleteCashWallet(wallet.id),
      );
      if (deleted && mounted) Navigator.of(context).pop(true);
      return;
    }
    final outcome = await showQirshSheet<DeleteWalletOutcome>(
      context,
      title: context.tr('deleteWalletTitle', args: [name]),
      builder: (_) => MoveAllSheet(account: wallet, balance: balance),
    );
    if (!mounted || outcome == null || outcome == DeleteWalletOutcome.cancelled) {
      return;
    }
    if (outcome == DeleteWalletOutcome.deleted) {
      Navigator.of(context).pop(true);
    } else if (outcome == DeleteWalletOutcome.addAccount) {
      await Navigator.of(context).push(
        MotionPageRoute<void>(builder: (_) => const AccountTypeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final language = Localizations.localeOf(context).languageCode;
    final balances = ref.watch(balancesProvider).value ?? [];
    final wallet = widget.wallet;
    final wallets = balances
        .where(
          (b) =>
              b.account.type == AccountType.cashWallet &&
              b.account.currency == _currency,
        )
        .toList();
    final others = wallet == null
        ? wallets
        : wallets.where((b) => b.account.id != wallet.id).toList();
    final first = others.isEmpty;
    final defaultWallet = wallets.where((b) => b.account.isDefault).firstOrNull;
    final lockedDefault = wallet == null ? first : wallet.isDefault;
    final makeDefault = lockedDefault ? true : _makeDefault;
    final needsTitle = wallet == null
        ? !first && _title.text.trim().isEmpty
        : _title.text.trim().isEmpty &&
              others.any(
                (b) =>
                    b.account.name == null || b.account.name!.trim().isEmpty,
              );
    final defaultName = defaultWallet == null
        ? context.tr('cash')
        : accountName(context, defaultWallet.account);
    final subtitle = wallet == null
        ? first
              ? context.tr('firstDefaultNote', args: [_currency])
              : makeDefault
              ? context.tr('willBeDefault', args: [_currency])
              : needsTitle
              ? context.tr('defaultStaysShort', args: [defaultName])
              : context.tr(
                  'defaultStays',
                  args: [defaultName, _currency],
                )
        : makeDefault
        ? context.tr('defaultNow', args: [defaultName, _currency])
        : context.tr('defaultNow', args: [defaultName, _currency]);
    final canSave = !_saving && !needsTitle;
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );

    final children = <Widget>[
      const SizedBox(height: 4),
      // Currency
      CaptionedField(
        caption: context.tr('currency'),
        child: wallet == null
            ? Semantics(
                button: true,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('walletCurrency'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickCurrency,
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: scheme.outline),
                      ),
                      child: Row(
                        children: [
                          Text(
                            _currency,
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.bodyLarge!.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              currencyName(_currency, language) ?? '',
                              overflow: TextOverflow.ellipsis,
                              style: muted.copyWith(fontSize: 14),
                            ),
                          ),
                          Icon(
                            Icons.arrow_drop_down,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(
                      _currency,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        currencyName(_currency, language) ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: muted.copyWith(fontSize: 14),
                      ),
                    ),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              context.tr('cantBeChanged'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: muted.copyWith(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
      // Title
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: CaptionedField(
          caption: context.tr('titleOptional'),
          child: TextFormField(
            key: const Key('walletTitle'),
            controller: _title,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: context.tr('titlePlaceholder'),
              errorText: needsTitle ? context.tr('titleNeeded') : null,
            ),
          ),
        ),
      ),
      // Make default
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: InsetGroupedRows(
          children: [
            _DefaultToggleRow(
              key: const Key('walletDefaultToggle'),
              title: context.tr('makeDefaultFor', args: [_currency]),
              subtitle: subtitle,
              value: makeDefault,
              locked: lockedDefault,
              onChanged: (v) => setState(() => _makeDefault = v),
            ),
          ],
        ),
      ),
      if (wallet == null)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: CaptionedField(
            caption: context.tr('openingBalanceOptional'),
            child: AmountRestyler(
              controller: _opening,
              currency: _currency,
              onRestyled: () => setState(() {}),
              child: TextFormField(
                key: const Key('walletOpening'),
                controller: _opening,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [ref.moneyFormatter(_currency)],
                textDirection: TextDirection.ltr,
                textAlign: numberAlign(context),
                decoration: InputDecoration(
                  hintText: '$_currency ${ref.digits('0.00')}',
                ),
                validator: (text) {
                  if ((text ?? '').trim().isEmpty) return null;
                  return ref.parseMoney(text!, _currency) == null
                      ? context.tr('amountInvalid')
                      : null;
                },
              ),
            ),
          ),
        ),
      const SizedBox(height: 20),
      PillButton(
        key: const Key('saveWallet'),
        label: wallet == null
            ? context.tr('addCashWallet')
            : context.tr('save'),
        onPressed: canSave ? () => _save(needsTitle: needsTitle) : null,
      ),
      if (wallet != null) ...[
        const SizedBox(height: 10),
        DeletePillButton(
          key: const Key('deleteWallet'),
          label: context.tr('deleteCashWallet'),
          onPressed: _saving ? null : () => _delete(wallet),
        ),
      ],
    ];
    return Form(
      key: _form,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// The "Make default for EGP" row: a Switch, and a lock when it can't change.
class _DefaultToggleRow extends StatelessWidget {
  const _DefaultToggleRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.locked,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final bool locked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return MergeSemantics(
      child: InkWell(
        onTap: locked ? null : () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (locked) ...[
                const SizedBox(width: 10),
                Icon(Icons.lock_outline, size: 16, color: muted),
              ],
              const SizedBox(width: 8),
              Switch(
                value: value,
                onChanged: locked ? null : onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pick where all the money of [account] goes, then move it and delete the
/// Account: a Cash Wallet that is deleted (ADR 0036), or the Goal Account of a
/// [goal] that is stopped or used (ADR 0053), whose money may also leave for
/// External.
class MoveAllSheet extends ConsumerStatefulWidget {
  const MoveAllSheet({
    super.key,
    required this.account,
    required this.balance,
    this.goal,
    this.use,
  });

  final Account account;
  final Money balance;
  final Goal? goal;

  /// Null when the [goal] is stopped. [intro] is what the start of its Trip
  /// says.
  final ({bool reached, String? intro})? use;

  @override
  ConsumerState<MoveAllSheet> createState() => _MoveAllSheetState();
}

class _MoveAllSheetState extends ConsumerState<MoveAllSheet> {
  final _fee = TextEditingController();

  /// Empty for External.
  String? _toId;
  Rate? _typedRate;
  String? _typedRateKey;
  bool _saving = false;

  @override
  void dispose() {
    _fee.dispose();
    super.dispose();
  }

  Future<void> _typeRate(Account to) async {
    final rate = await showRateDialog(
      context,
      currency: to.currency,
      home: widget.account.currency,
    );
    if (rate == null || !mounted) return;
    setState(() {
      _typedRate = rate;
      _typedRateKey = '${to.currency}>${widget.account.currency}';
    });
  }

  Future<void> _move(Account? to, DayRate? rate, Money? fee) async {
    if (_saving) return;
    setState(() => _saving = true);
    final wallet = widget.account;
    final today = CalendarDay.of(ref.read(clockProvider)());
    final cross = to != null && to.currency != wallet.currency;
    final home = ref.read(settingsProvider).value?.defaultCurrency;
    DayRate? feeRate;
    if (fee != null && home != null && wallet.currency != home) {
      feeRate = ref
          .read(dayRateProvider((from: wallet.currency, to: home, day: today)))
          .value;
      feeRate ??= await ref
          .read(ratesRepositoryProvider)
          .dayRate(wallet.currency, home, today);
    }
    if (!mounted) return;
    final done = await saveOrShowError(
      context,
      () => ref
          .read(entriesRepositoryProvider)
          .moveAllAndDelete(
            title: defaultTitle(
              type: cross ? EntryType.exchange : EntryType.transfer,
              tr: context.tr,
            ),
            feeTitle: defaultTitle(
              type: EntryType.expense,
              fee: true,
              tr: context.tr,
            ),
            fromId: wallet.id,
            toAccountId: to?.id,
            paidDate: today,
            rate: cross ? rate?.rate : null,
            fee: cross ? fee : null,
            feeRate: feeRate,
            reached: widget.use?.reached ?? false,
          ),
    );
    if (!mounted) return;
    if (done) {
      Navigator.of(context).pop(DeleteWalletOutcome.deleted);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final wallet = widget.account;
    final goal = widget.goal, use = widget.use;
    final balances = ref.watch(balancesProvider).value ?? [];
    final eligible = [
      for (final b in balances)
        if (b.account.id != wallet.id &&
            b.account.type != AccountType.creditCard)
          b,
    ];
    final cash = [
      for (final b in eligible)
        if (b.account.type == AccountType.cashWallet) b,
    ];
    final banks = [
      for (final b in eligible)
        if (b.account.type == AccountType.bankAccount) b,
    ];
    // The Account a Goal sits under, else the default wallet of this currency
    // if it has one, else the first.
    final preferred =
        eligible.where((b) => b.account.id == goal?.parentId).firstOrNull ??
        eligible
            .where(
              (b) =>
                  b.account.isDefault &&
                  b.account.currency == wallet.currency,
            )
            .firstOrNull ??
        eligible.firstOrNull;
    final external =
        goal != null && (_toId == '' || _toId == null && preferred == null);
    final selectedId = external
        ? null
        : _toId != null && eligible.any((b) => b.account.id == _toId)
        ? _toId
        : preferred?.account.id;
    final to = eligible
        .where((b) => b.account.id == selectedId)
        .firstOrNull
        ?.account;
    final cross = to != null && to.currency != wallet.currency;
    final today = CalendarDay.of(ref.watch(clockProvider)());
    final key = to == null
        ? null
        : (from: to.currency, to: wallet.currency, day: today);
    final lookup = cross ? ref.watch(dayRateProvider(key!)) : null;
    final typedFor = to == null
        ? null
        : '${to.currency}>${wallet.currency}';
    final rate = _typedRate != null && _typedRateKey == typedFor
        ? DayRate(_typedRate!, wallet.currency, RateKind.manual)
        : lookup?.value;
    final feeText = _fee.text.trim();
    final fee = cross && feeText.isNotEmpty
        ? ref.parseMoney(_fee.text, wallet.currency)
        : null;
    final String? feeError = !cross || feeText.isEmpty
        ? null
        : fee == null
        ? context.tr('amountInvalid')
        : fee.minorUnits >= widget.balance.minorUnits
        ? context.tr('feeTooLarge')
        : null;
    final feeValid = cross && feeText.isNotEmpty ? fee != null && feeError == null : true;
    final feeAmount = cross && feeText.isNotEmpty && feeError == null ? fee : null;
    final sent = Money(
      widget.balance.minorUnits - (feeAmount?.minorUnits ?? 0),
      wallet.currency,
    );
    final received = cross && rate != null && sent.minorUnits > 0
        ? rate.rate.inverse().convert(sent, to.currency)
        : null;
    final canMove =
        (to != null || external) &&
        !_saving &&
        (!cross ||
            (rate != null && sent.minorUnits > 0 && feeValid && received != null));

    Widget row(AccountSheetBalance b) => _DestinationRow(
      key: Key('walletDest.${b.account.id}'),
      account: b.account,
      balance: b.balance,
      selected: b.account.id == selectedId,
      note: b.account.id == goal?.parentId ? context.tr('goalHoldsThis') : null,
      onTap: () => setState(() {
        _toId = b.account.id;
        _typedRate = null;
        _typedRateKey = null;
      }),
    );

    final children = <Widget>[
      const SizedBox(height: 4),
      if (use?.intro case final intro?)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
          child: Text(intro, style: muted.copyWith(fontSize: 14)),
        ),
      // What is in the wallet.
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.tr(goal == null ? 'inThisWallet' : 'goalWholeBalance'),
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: MoneyText(
                  widget.balance,
                  style: theme.textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      if (eligible.isEmpty && goal == null) ...[
        const SizedBox(height: 8),
        InfoBanner(
          icon: Icons.info_outline,
          text: context.tr('noWalletDestination'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
          child: Text(context.tr('creditCantTake'), style: muted),
        ),
        PillButton(
          kind: PillKind.outlined,
          icon: Icons.add,
          label: context.tr('addAnAccount'),
          onPressed: () =>
              Navigator.of(context).pop(DeleteWalletOutcome.addAccount),
        ),
        const SizedBox(height: 10),
        PillButton(
          key: const Key('moveAndDelete'),
          kind: PillKind.destructive,
          label: context.tr('moveAndDelete'),
          onPressed: null,
        ),
        const SizedBox(height: 4),
        PillButton(
          kind: PillKind.ghost,
          label: context.tr('cancel'),
          onPressed: () =>
              Navigator.of(context).pop(DeleteWalletOutcome.cancelled),
        ),
      ] else ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
          child: Text(
            context
                .tr(goal == null ? 'moveMoneyTo' : 'goalMoveTo')
                .toUpperCase(),
            style: theme.textTheme.labelSmall!.copyWith(
              fontSize: 11,
              color: scheme.onSurfaceVariant,
              letterSpacing: Localizations.localeOf(context).languageCode == 'ar'
                  ? 0
                  : 1.3,
              fontWeight: Localizations.localeOf(context).languageCode == 'ar'
                  ? FontWeight.w600
                  : FontWeight.w500,
            ),
          ),
        ),
        if (goal != null) ...[
          _DestinationRow(
            key: const Key('walletDest.external'),
            note: context.tr('goalToExternal'),
            selected: external,
            onTap: () => setState(() => _toId = ''),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Divider(height: 1),
          ),
        ],
        if (cash.isNotEmpty) ...[
          _carryCaption(context, context.tr('cashWallets')),
          for (final b in cash) row(b),
        ],
        if (banks.isNotEmpty) ...[
          _carryCaption(context, context.tr('bankAccounts')),
          for (final b in banks) row(b),
        ],
        if (cross) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${context.tr('dayRate')} · ',
                              style: muted,
                            ),
                            TextSpan(
                              text: rate == null
                                  ? context.tr('rateMissing')
                                  : rateMoneyLine(
                                      to.currency,
                                      rate.rate,
                                      wallet.currency,
                                      marks: ref.marks,
                                      arabicIndic: ref.arabicIndic,
                                    ),
                              style: muted.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    TextButton(
                      key: const Key('typeWalletRate'),
                      onPressed: () => _typeRate(to),
                      child: Text(context.tr('typeARate')),
                    ),
                  ],
                ),
                if (received != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${context.tr('arrivesAs')} ',
                            style: muted,
                          ),
                        ),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: MoneyText(
                              received,
                              style: theme.textTheme.bodyMedium!.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // A Fee would be an Expense, which a Goal Account can't have.
          if (goal == null) ...[
            const SizedBox(height: 14),
            CaptionedField(
              caption: context.tr('foreignFeeOptional'),
              child: AmountRestyler(
                controller: _fee,
                currency: wallet.currency,
                onRestyled: () => setState(() {}),
                child: TextFormField(
                  key: const Key('walletFee'),
                  controller: _fee,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [ref.moneyFormatter(wallet.currency)],
                  textDirection: TextDirection.ltr,
                  textAlign: numberAlign(context),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: '${wallet.currency} ${ref.digits('0.00')}',
                    errorText: feeError,
                  ),
                ),
              ),
            ),
          ],
        ],
        if (use != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
            child: Text(
              context.tr('goalUseNote', args: [isolate(goal!.name)]),
              style: muted,
            ),
          ),
        const SizedBox(height: 18),
        PillButton(
          key: const Key('moveAndDelete'),
          kind: goal == null ? PillKind.destructive : PillKind.primary,
          label: goal == null
              ? context.tr('moveAndDelete')
              : context.tr(
                  use == null ? 'goalStopAndUse' : 'goalUseAmount',
                  args: [
                    moneyShortLine(
                      widget.balance,
                      Localizations.localeOf(context).toLanguageTag(),
                      arabicIndic: ref.arabicIndic,
                      marks: ref.marks,
                    ),
                  ],
                ),
          onPressed: canMove ? () => _move(to, rate, feeAmount) : null,
        ),
        const SizedBox(height: 4),
        PillButton(
          kind: PillKind.ghost,
          label: context.tr(use?.intro == null ? 'cancel' : 'notNow'),
          onPressed: () =>
              Navigator.of(context).pop(DeleteWalletOutcome.cancelled),
        ),
      ],
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _carryCaption(BuildContext context, String text) {
    final theme = Theme.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 14, 12, 4),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall!.copyWith(
          fontSize: 11,
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: arabic ? 0 : 1.3,
          fontWeight: arabic ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}

typedef AccountSheetBalance = ({Account account, Money balance});

/// One Account the money can move to in [MoveAllSheet]; External without one.
class _DestinationRow extends StatelessWidget {
  const _DestinationRow({
    super.key,
    this.account,
    this.balance,
    required this.selected,
    required this.onTap,
    this.note,
  });

  final Account? account;
  final Money? balance;
  final bool selected;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final account = this.account, balance = this.balance;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    account == null ? Icons.public : accountIcon(account.type),
                    size: 20,
                    color: scheme.primary,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              account == null
                                  ? context.tr('external')
                                  : accountName(context, account),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyLarge!.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (account?.type == AccountType.cashWallet &&
                              account!.isDefault) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: WalletDefaultTag(),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (note case final note?)
                        Text(
                          note,
                          style: theme.textTheme.bodySmall!.copyWith(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (account != null && balance != null)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: MoneyText(
                        balance,
                        owed: account.type.owesBelowZero,
                        style: theme.textTheme.bodyMedium!.copyWith(fontSize: 14),
                      ),
                    ),
                  ),
                if (selected)
                  Icon(Icons.check, size: 20, color: scheme.primary)
                else
                  const SizedBox(width: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The small primary "Default" pill after a default wallet's name.
/// The small primary "Default" pill after a default wallet's name.
class WalletDefaultTag extends StatelessWidget {
  const WalletDefaultTag({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        context.tr('walletDefault'),
        style: theme.textTheme.labelSmall!.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.onPrimary,
        ),
      ),
    );
  }
}
