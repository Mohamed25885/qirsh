import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/motion.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import '../entries/add_entry_screen.dart';
import '../reminders/reminder_permission.dart';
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
  late final _amount = TextEditingController(
    text: groupedAmount(_initialAmount() ?? ''),
  );
  late final _statement = TextEditingController(
    text: widget.account?.statementDay?.toString(),
  );
  late final _due = TextEditingController(
    text: widget.account?.dueDay?.toString(),
  );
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
    final decimals = Money.decimalsOf(a!.currency);
    final digits = minor.toString().padLeft(decimals + 1, '0');
    return decimals == 0
        ? digits
        : '${digits.substring(0, digits.length - decimals)}'
              '.${digits.substring(digits.length - decimals)}';
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _statement.dispose();
    _due.dispose();
    super.dispose();
  }

  Future<void> _pickCurrency() async {
    final picked = await showMotionSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const CurrencySheet(),
    );
    if (picked != null) setState(() => _currency = picked);
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(accountsRepositoryProvider);
    final currency = _currency!;
    var amount = Money.tryParse(_amount.text, currency);
    if (amount != null && _belowZero && !_isCredit) amount = -amount;
    final id = widget.account?.id;
    final saved = await saveOrShowError(
      context,
      () => _isCredit
          ? repo.saveCreditCard(
              id,
              name: _name.text,
              limit: amount!,
              statementDay: parseWholeNumber(_statement.text)!,
              dueDay: parseWholeNumber(_due.text)!,
            )
          : repo.saveBankAccount(
              id,
              name: _name.text,
              currency: currency,
              openingBalance: amount,
            ),
    );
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
      final parts = moneyParts(
        balance ?? Money(0, account.currency),
        Localizations.localeOf(context).toLanguageTag(),
      );
      final move = await showBlockedDialog(
        context,
        title: context.tr('settleTitle', args: [name]),
        message: context.tr(
          'settleBody',
          args: [
            name,
            '$ltrIsolateStart${parts.currency} '
                '${parts.whole}${parts.fraction}$ltrIsolateEnd',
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

  String? _day(String? text) {
    final day = parseWholeNumber(text ?? '');
    return day == null || day < 1 || day > 31 ? context.tr('dayInvalid') : null;
  }

  @override
  Widget build(BuildContext context) {
    final currency = _currency;
    final account = widget.account;
    final cards = ref.watch(debitCardsFor(account?.id ?? ''));
    final title = context.tr(
      _isCredit
          ? (_editing ? 'editCreditCard' : 'addCreditCard')
          : (_editing ? 'editBankAccount' : 'addBankAccount'),
    );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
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
                    CaptionedField(
                      caption: context.tr('name'),
                      child: TextFormField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        validator: (t) => (t ?? '').trim().isEmpty
                            ? context.tr('nameRequired')
                            : null,
                      ),
                    ),
                    CaptionedField(
                      caption: context.tr('currency'),
                      // Fixed once there is an Account: its Legs are in it.
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _editing ? null : _pickCurrency,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            enabled: !_editing,
                            suffixIcon: _editing
                                ? null
                                : const Icon(Icons.arrow_drop_down),
                          ),
                          child: Text(currency ?? ''),
                        ),
                      ),
                    ),
                    CaptionedField(
                      caption: context.tr(
                        _isCredit ? 'creditLimit' : 'openingBalance',
                      ),
                      // Grouped (50,000.00) whenever it is not being edited.
                      child: Focus(
                        onFocusChange: (focused) {
                          if (!focused) {
                            _amount.text = groupedAmount(_amount.text);
                          }
                        },
                        child: TextFormField(
                          controller: _amount,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textDirection: TextDirection.ltr,
                          textAlign: numberAlign(context),
                          decoration: InputDecoration(
                            hintText: ref.digits('0'),
                          ),
                          validator: (t) {
                            final empty = (t ?? '').trim().isEmpty;
                            if (empty && !_isCredit) return null;
                            return currency == null ||
                                    Money.tryParse(t ?? '', currency) == null
                                ? context.tr('amountInvalid')
                                : null;
                          },
                        ),
                      ),
                    ),
                    if (!_isCredit)
                      InsetGroupedRows(
                        children: [
                          ToggleRow(
                            title: context.tr('startsBelowZero'),
                            value: _belowZero,
                            onChanged: (on) => setState(() => _belowZero = on),
                          ),
                        ],
                      ),
                    if (_isCredit) ...[
                      CaptionedField(
                        caption: context.tr('statementDay'),
                        child: TextFormField(
                          controller: _statement,
                          keyboardType: TextInputType.number,
                          textDirection: TextDirection.ltr,
                          textAlign: numberAlign(context),
                          validator: _day,
                        ),
                      ),
                      CaptionedField(
                        caption: context.tr('dueDay'),
                        child: TextFormField(
                          controller: _due,
                          keyboardType: TextInputType.number,
                          textDirection: TextDirection.ltr,
                          textAlign: numberAlign(context),
                          validator: _day,
                        ),
                      ),
                    ],
                    if (_editing && !_isCredit) ...[
                      SectionCaption(context.tr('debitCards')),
                      if (cards.isNotEmpty)
                        InsetGroupedRows(
                          children: [
                            for (final d in cards)
                              NavRow(
                                title: d.name,
                                subtitle:
                                    '$ltrIsolateStart•••• ${ref.digits(d.last4)}'
                                    '$ltrIsolateEnd',
                                onTap: () => _editCard(d),
                              ),
                          ],
                        ),
                      TextButton(
                        onPressed: () => _editCard(null),
                        child: Text(context.tr('addDebitCard')),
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
                  label: context.tr('save'),
                  onPressed: currency == null || _saving ? null : _save,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editCard(DebitCard? card) => showMotionDialog<void>(
    context: context,
    builder: (_) =>
        _DebitCardDialog(bankAccountId: widget.account!.id, card: card),
  );
}

/// Adds or edits one Debit Card: a name and the last 4 digits.
class _DebitCardDialog extends ConsumerStatefulWidget {
  const _DebitCardDialog({required this.bankAccountId, this.card});

  final String bankAccountId;
  final DebitCard? card;

  @override
  ConsumerState<_DebitCardDialog> createState() => _DebitCardDialogState();
}

class _DebitCardDialogState extends ConsumerState<_DebitCardDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.card?.name);
  late final _last4 = TextEditingController(text: widget.card?.last4);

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
    final saved = await saveOrShowError(
      context,
      () => card == null
          ? repo.addDebitCard(
              widget.bankAccountId,
              name: _name.text,
              last4: last4,
            )
          : repo.updateDebitCard(card.id, name: _name.text, last4: last4),
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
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
    title: context.tr(widget.card == null ? 'addDebitCard' : 'editDebitCard'),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            autofocus: true,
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
      if (widget.card != null) ...[
        const SizedBox(width: 16),
        DialogAction(
          label: context.tr('delete'),
          amber: true,
          onPressed: _delete,
        ),
      ],
    ],
  );
}
