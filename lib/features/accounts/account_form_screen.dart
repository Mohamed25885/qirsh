import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/number_marks.dart';
import '../../core/format_money.dart';
import '../../core/motion/motion.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/card_preview.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import '../../domain/reminders.dart' show cardDueDaysBefore;
import '../entries/add_entry_screen.dart';
import '../reminders/reminder_permission.dart';
import 'account_display.dart';
import 'accounts_providers.dart';

/// Adds or edits a Bank Account or a Credit Card ([account] given). A Bank
/// Account being edited also lists its Debit Cards. The currency is chosen
/// once, when the Account is created (ADR 0015).
class AccountFormScreen extends ConsumerStatefulWidget {
  const AccountFormScreen({super.key, required this.type, this.account});

  final AccountType type;
  final Account? account;

  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.account?.name);
  late final _amount = TextEditingController(text: _initialAmount() ?? '');
  late int? _statementDay = widget.account?.statementDay;
  late int? _dueDay = widget.account?.dueDay;
  late final _last4 = TextEditingController(text: widget.account?.last4);
  late final _owed = TextEditingController(text: _initialOwed() ?? '');
  late bool _owes = _isCredit && (widget.account?.openingBalance ?? 0) < 0;

  /// Debit Cards added before the Bank Account exists: saved with it.
  final _newCards = <NewDebitCard>[];
  late String? _currency =
      widget.account?.currency ??
      ref.read(settingsProvider).value?.defaultCurrency;
  late bool _belowZero = (widget.account?.openingBalance ?? 0) < 0;
  bool _saving = false;

  bool get _isCredit => widget.type == AccountType.creditCard;
  bool get _editing => widget.account != null;

  String? _initialAmount() {
    final a = widget.account;
    // The amount is typed without a sign; "below zero" is its own switch.
    final minor = a == null
        ? 0
        : (_isCredit ? a.creditLimit! : a.openingBalance.abs());
    if (minor <= 0) return null;
    return ref.amountText(Money(minor, a!.currency));
  }

  String? _initialOwed() {
    final a = widget.account;
    if (a == null || !_isCredit || a.openingBalance >= 0) return null;
    return ref.amountText(Money(-a.openingBalance, a.currency));
  }

  @override
  void dispose() {
    _last4.dispose();
    _owed.dispose();
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickCurrency() async {
    final picked = await showCurrencySheet(context, selected: _currency);
    if (picked != null) setState(() => _currency = picked);
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(accountsRepositoryProvider);
    final currency = _currency!;
    var amount = ref.parseMoney(_amount.text, currency);
    if (amount != null && _belowZero && !_isCredit) amount = -amount;
    final id = widget.account?.id;
    final owed = _owes ? ref.parseMoney(_owed.text, currency) : null;
    if (_isCredit && _owes && owed == null) {
      // The validator stops this first; never save an owed card as owing none.
      setState(() => _saving = false);
      return;
    }
    final saved = await saveOrShowError(context, () async {
      if (_isCredit) {
        final last4 = westernDigits(_last4.text);
        return repo.saveCreditCard(
          id,
          name: _name.text,
          terms: CreditCardTerms(
            limit: amount!,
            statementDay: _statementDay!,
            dueDay: _dueDay!,
            last4: last4.isEmpty ? null : last4,
            owed: owed,
          ),
        );
      }
      if (id != null) {
        return repo.updateBankAccount(
          id,
          name: _name.text,
          openingBalance: amount,
        );
      }
      await repo.createBankAccountWithCards(
        name: _name.text,
        currency: currency,
        openingBalance: amount,
        cards: _newCards,
      );
    });
    if (!mounted) return;
    if (saved) {
      // A Credit Card has a Due Day, so a Reminder for it may be wanted
      // (ADR 0024).
      if (_isCredit) await askToRemindOnce(context, ref);
      if (mounted) Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final account = widget.account!;
    final balance = ref
        .read(balancesProvider)
        .value
        ?.firstWhere((b) => b.account.id == account.id)
        .balance;
    if (balance == null || balance.minorUnits != 0) {
      final name = isolate(account.name ?? '');
      final move = await showBlockedDialog(
        context,
        title: context.tr('settleTitle', args: [name]),
        message: context.tr(
          'settleBody',
          args: [
            name,
            moneyLine(
              balance ?? Money(0, account.currency),
              Localizations.localeOf(context).toLanguageTag(),
              arabicIndic: ref.arabicIndic,
              marks: ref.marksNow,
            ),
          ],
        ),
        actionLabel: context.tr('moveMoney'),
      );
      if (move && mounted) {
        await Navigator.of(context).push(
          MotionPageRoute<void>(
            builder: (_) =>
                AddEntryScreen(account: account, startAsTransfer: true),
          ),
        );
      }
      return;
    }
    final entries = await ref
        .read(accountsRepositoryProvider)
        .entryCount(account.id);
    if (!mounted) return;
    final ok = await showConfirmDialog(
      context,
      title: context.tr('deleteConfirm', args: [isolate(account.name ?? '')]),
      message: ref.digits(context.plural('deleteAccountBody', entries)),
    );
    if (!ok || !mounted) return;
    final deleted = await saveOrShowError(
      context,
      () => ref.read(accountsRepositoryProvider).delete(account.id),
    );
    if (deleted && mounted) Navigator.of(context).pop();
  }

  /// A day of the month, picked from a sheet of 1 to 31 and shown as "20th".
  Widget _dayField(String caption, int? day, ValueChanged<int> onPicked) {
    return Expanded(
      child: CaptionedField(
        sentenceCase: true,
        caption: caption,
        child: FormField<int>(
          key: ValueKey('$caption:$day'),
          initialValue: day,
          validator: (d) => d == null ? context.tr('dayInvalid') : null,
          builder: (field) => InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showPickerSheet<int?>(
                context,
                title: caption,
                selected: day,
                expanding: true,
                options: [
                  for (var d = 1; d <= 31; d++)
                    (
                      value: d,
                      label: dayOfMonthLabel(context, d, ref.digits),
                      leading: null,
                    ),
                ],
              );
              if (picked?.value != null) onPicked(picked!.value!);
            },
            child: InputDecorator(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                errorText: field.errorText,
              ),
              child: Text(
                day == null ? '' : dayOfMonthLabel(context, day, ref.digits),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _currencyChips() {
    final fixed = _currency;
    if (_editing) {
      return ChipRow(
        children: [
          ChoiceChip(
            label: Text(fixed ?? ''),
            selected: true,
            showCheckmark: false,
          ),
        ],
      );
    }
    final quick = <String>{
      ?ref.watch(settingsProvider).value?.defaultCurrency,
      'EGP',
      'USD',
      'EUR',
    }.take(3).toList();
    if (fixed != null && !quick.contains(fixed)) quick.add(fixed);
    return ChipRow(
      children: [
        for (final c in quick)
          ChoiceChip(
            label: Text(c),
            selected: c == fixed,
            showCheckmark: false,
            onSelected: (_) => setState(() => _currency = c),
          ),
        ActionChip(
          avatar: const Icon(Icons.search, size: 18),
          label: Text(context.tr('moreCurrencies')),
          onPressed: _pickCurrency,
        ),
      ],
    );
  }

  /// A typed amount field: left to right, with the currency code in front.
  Widget _amountField(
    TextEditingController controller, {
    required String? Function(String?) validator,
  }) => AmountRestyler(
    controller: controller,
    currency: _currency ?? '',
    onRestyled: () => setState(() {}),
    child: Focus(
      // Left to right all through, so the currency code sits on the left in
      // Arabic too (the digits do already).
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [ref.moneyFormatter(_currency ?? '')],
          textAlign: TextAlign.left,
          decoration: InputDecoration(
            hintText: ref.digits('0'),
            prefixText: _currency == null ? null : '$_currency  ',
          ),
          validator: validator,
        ),
      ),
    ),
  );

  Widget _preview() {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final currency = _currency;
    final name = _name.text.trim();
    final amount = currency == null
        ? null
        : ref.parseMoney(_amount.text, currency);
    if (_isCredit) {
      final due = _dueDay;
      final last4 = westernDigits(_last4.text);
      return CardPreview(
        icon: Icons.credit_card_outlined,
        title: name.isEmpty ? context.tr('creditCard') : name,
        number:
            '•••• •••• •••• '
            '${last4.isEmpty ? '••••' : ref.digits(last4)}',
        startLine: context.tr(
          'limitLabel',
          args: [
            amount == null
                ? currency ?? ''
                : moneyLine(
                    amount,
                    locale,
                    arabicIndic: ref.arabicIndic,
                    marks: ref.marks,
                  ),
          ],
        ),
        endLine: due == null
            ? null
            : context.tr(
                'dueOnThe',
                args: [dayOfMonthLabel(context, due, ref.digits)],
              ),
      );
    }
    final shown = amount ?? (currency == null ? null : Money(0, currency));
    return CardPreview(
      icon: Icons.account_balance_outlined,
      title: name.isEmpty ? context.tr('bankAccount') : name,
      number: shown == null
          ? ''
          : moneyLine(
              shown,
              locale,
              arabicIndic: ref.arabicIndic,
              marks: ref.marks,
            ),
      startLine: context.tr(
        _belowZero ? 'startsBelowZero' : 'openingBalanceShort',
      ),
      endLine: ref.digits(
        context.plural(
          'debitCardCount',
          _editing
              ? ref.watch(debitCardsFor(widget.account!.id)).length
              : _newCards.length,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = _currency;
    final account = widget.account;
    final cards = ref.watch(debitCardsFor(account?.id ?? ''));
    final title = context.tr(
      _isCredit
          ? (_editing ? 'editCreditCard' : 'newCreditCard')
          : (_editing ? 'editBankAccount' : 'newBankAccount'),
    );
    final due = _dueDay;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [if (_editing) DeleteBinButton(onPressed: _delete)],
      ),
      body: Form(
        key: _form,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    ListenableBuilder(
                      listenable: Listenable.merge([_name, _last4, _amount]),
                      builder: (_, _) => _preview(),
                    ),
                    SectionCaption(
                      context.tr(_isCredit ? 'theCard' : 'theAccount'),
                    ),
                    if (_isCredit)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          Expanded(flex: 3, child: _nameField()),
                          Expanded(
                            flex: 2,
                            child: CaptionedField(
                              sentenceCase: true,
                              caption: context.tr('last4'),
                              child: TextFormField(
                                controller: _last4,
                                keyboardType: TextInputType.number,
                                textDirection: TextDirection.ltr,
                                textAlign: numberAlign(context),
                                maxLength: 4,
                                buildCounter: (
                                  _, {
                                  required currentLength,
                                  required isFocused,
                                  maxLength,
                                }) => null,
                                validator: (t) =>
                                    (t ?? '').isEmpty ||
                                        AccountsRepository.last4Pattern
                                            .hasMatch(westernDigits(t!))
                                    ? null
                                    : context.tr('last4Invalid'),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      _nameField(),
                    _currencyChips(),
                    if (_isCredit) ...[
                      SectionCaption(context.tr('limitAndBilling')),
                      CaptionedField(
                        sentenceCase: true,
                        caption: context.tr('creditLimit'),
                        child: _amountField(
                          _amount,
                          validator: (t) =>
                              currency == null ||
                                  ref.parseMoney(t ?? '', currency) == null
                              ? context.tr('amountInvalid')
                              : null,
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          _dayField(
                            context.tr('statementDay'),
                            _statementDay,
                            (d) => setState(() => _statementDay = d),
                          ),
                          _dayField(
                            context.tr('dueDay'),
                            _dueDay,
                            (d) => setState(() => _dueDay = d),
                          ),
                        ],
                      ),
                      if (due != null) ...[
                        const SizedBox(height: 16),
                        InfoBanner(
                          icon: Icons.notifications_none,
                          text: context.tr(
                            'remindNote',
                            args: [
                              ref.digits('$cardDueDaysBefore'),
                              dayOfMonthLabel(context, due, ref.digits),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      InsetGroupedRows(
                        children: [
                          ToggleRow(
                            title: context.tr('owedToggle'),
                            subtitle: context.tr('owedToggleSub'),
                            value: _owes,
                            onChanged: (on) => setState(() => _owes = on),
                          ),
                        ],
                      ),
                      Fold(
                        show: _owes,
                        child: CaptionedField(
                          sentenceCase: true,
                          caption: context.tr('owedNow'),
                          child: _amountField(
                            _owed,
                            validator: (t) =>
                                !_owes ||
                                    (currency != null &&
                                        ref.parseMoney(t ?? '', currency) !=
                                            null)
                                ? null
                                : context.tr('amountInvalid'),
                          ),
                        ),
                      ),
                    ] else ...[
                      CaptionedField(
                        sentenceCase: true,
                        caption: context.tr('openingBalance'),
                        child: _amountField(
                          _amount,
                          validator: (t) =>
                              (t ?? '').trim().isEmpty ||
                                  (currency != null &&
                                      ref.parseMoney(t!, currency) != null)
                              ? null
                              : context.tr('amountInvalid'),
                        ),
                      ),
                      InsetGroupedRows(
                        children: [
                          ToggleRow(
                            title: context.tr('startsBelowZero'),
                            subtitle: context.tr('startsBelowZeroSub'),
                            value: _belowZero,
                            onChanged: (on) => setState(() => _belowZero = on),
                          ),
                        ],
                      ),
                      SectionCaption(context.tr('debitCards')),
                      InsetGroupedRows(
                        children: [
                          if (_editing)
                            for (final d in cards)
                              NavRow(
                                icon: Icons.credit_card_outlined,
                                title: d.name,
                                subtitle:
                                    '$ltrIsolateStart•••• ${ref.digits(d.last4)}'
                                    '$ltrIsolateEnd',
                                onTap: () => _editCard(d),
                              )
                          else
                            for (final (i, d) in _newCards.indexed)
                              NavRow(
                                icon: Icons.credit_card_outlined,
                                title: d.name,
                                subtitle:
                                    '$ltrIsolateStart•••• ${ref.digits(d.last4)}'
                                    '$ltrIsolateEnd',
                                onTap: () => _editNewCard(i),
                              ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: () => _editing
                                  ? _editCard(null)
                                  : _editNewCard(null),
                              icon: const Icon(Icons.add),
                              label: Text(context.tr('addDebitCard')),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_editing) ...[
                      const SizedBox(height: 16),
                      DeletePillButton(
                        label: context.tr('deleteAccount'),
                        onPressed: _delete,
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: PillButton(
                  label: _editing
                      ? context.tr('save')
                      : context.tr(
                          _isCredit ? 'addCreditCard' : 'addBankAccount',
                        ),
                  onPressed: currency == null || _saving ? null : _save,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nameField() => CaptionedField(
    sentenceCase: true,
    caption: context.tr('name'),
    child: TextFormField(
      controller: _name,
      textInputAction: TextInputAction.next,
      validator: (t) =>
          (t ?? '').trim().isEmpty ? context.tr('nameRequired') : null,
    ),
  );

  Future<void> _editCard(DebitCard? card) => showMotionDialog<void>(
    context: context,
    builder: (_) =>
        _DebitCardDialog(bankAccountId: widget.account!.id, card: card),
  );

  /// Before the Bank Account exists a Debit Card is only kept here, and saved
  /// with it. [index] null adds one.
  Future<void> _editNewCard(int? index) async {
    final unsaved = index == null ? null : _newCards[index];
    final result = await showMotionDialog<_UnsavedCardResult>(
      context: context,
      builder: (_) => _DebitCardDialog(unsaved: unsaved),
    );
    if (result == null) return;
    setState(() {
      switch (result) {
        case _UnsavedCardKept(:final card):
          index == null ? _newCards.add(card) : _newCards[index] = card;
        case _UnsavedCardRemoved():
          if (index != null) _newCards.removeAt(index);
      }
    });
  }
}

/// What the Debit Card dialog gives back for a card that has no Bank Account
/// yet: the card to keep, or word that it was removed.
sealed class _UnsavedCardResult {}

final class _UnsavedCardKept extends _UnsavedCardResult {
  _UnsavedCardKept(this.card);
  final NewDebitCard card;
}

final class _UnsavedCardRemoved extends _UnsavedCardResult {}

/// Adds or edits one Debit Card: a name and the last 4 digits.
///
/// With a [bankAccountId] it saves the card itself. Without one (the Bank
/// Account isn't saved yet) it pops an [_UnsavedCardResult] for the [unsaved]
/// card being added or edited.
class _DebitCardDialog extends ConsumerStatefulWidget {
  const _DebitCardDialog({this.bankAccountId, this.card, this.unsaved});

  final String? bankAccountId;
  final DebitCard? card;
  final NewDebitCard? unsaved;

  @override
  ConsumerState<_DebitCardDialog> createState() => _DebitCardDialogState();
}

class _DebitCardDialogState extends ConsumerState<_DebitCardDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.card?.name ?? widget.unsaved?.name,
  );
  late final _last4 = TextEditingController(
    text: widget.card?.last4 ?? widget.unsaved?.last4,
  );

  @override
  void dispose() {
    _name.dispose();
    _last4.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(accountsRepositoryProvider);
    // Arabic-Indic digits are stored as Western ones.
    final last4 = westernDigits(_last4.text);
    final card = widget.card;
    if (widget.bankAccountId == null) {
      Navigator.of(context).pop<_UnsavedCardResult>(
        _UnsavedCardKept((name: _name.text.trim(), last4: last4)),
      );
      return;
    }
    final saved = await saveOrShowError(
      context,
      () => card == null
          ? repo.addDebitCard(
              widget.bankAccountId!,
              name: _name.text,
              last4: last4,
            )
          : repo.updateDebitCard(card.id, name: _name.text, last4: last4),
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    if (widget.bankAccountId == null) {
      Navigator.of(context).pop<_UnsavedCardResult>(_UnsavedCardRemoved());
      return;
    }
    final sure = await showConfirmDialog(
      context,
      title: context.tr('deleteConfirm', args: [isolate(widget.card!.name)]),
      message: context.tr('deleteCardBody'),
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrShowError(
      context,
      () =>
          ref.read(accountsRepositoryProvider).deleteDebitCard(widget.card!.id),
    );
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => QirshDialog(
    title: context.tr(
      widget.card == null && widget.unsaved == null
          ? 'addDebitCard'
          : 'editDebitCard',
    ),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            decoration: InputDecoration(labelText: context.tr('name')),
            validator: (t) =>
                (t ?? '').trim().isEmpty ? context.tr('nameRequired') : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _last4,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            maxLength: 4,
            decoration: InputDecoration(labelText: context.tr('last4')),
            validator: (t) {
              return AccountsRepository.last4Pattern.hasMatch(
                    westernDigits(t ?? ''),
                  )
                  ? null
                  : context.tr('last4Invalid');
            },
          ),
        ],
      ),
    ),
    actions: [
      DialogAction(
        label: context.tr('cancel'),
        onPressed: () => Navigator.of(context).pop(),
      ),
      DialogAction(label: context.tr('save'), onPressed: _save),
      // Delete is last and set apart, so it isn't hit by mistake.
      if (widget.card != null || widget.unsaved != null) ...[
        const SizedBox(width: 16),
        DialogAction(
          label: context.tr('delete'),
          destructive: true,
          onPressed: _delete,
        ),
      ],
    ],
  );
}
