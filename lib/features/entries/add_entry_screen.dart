import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/save_or_show_error.dart';
import '../../core/format_money.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/entries_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../accounts/account_display.dart';
import 'category_display.dart';
import 'entries_providers.dart';
import 'tag_picker.dart';

/// What the form is adding. A Card Payment is a Transfer whose destination is
/// a Credit Card, so it has no kind of its own (ADR 0016).
enum _Kind { expense, income, refund, transfer, exchange }

/// A side of a Transfer.
enum _Side { from, to }

/// The Add Entry form (Add Expense in theme.md): the amount first, then the
/// kind of Entry (Expense, Income, Refund, Transfer or Exchange), which
/// titles the screen, the Category grid, the Account and the Paid Date. An
/// amount in a foreign currency also shows its Day's Rate (ADR 0017).
class AddEntryScreen extends ConsumerStatefulWidget {
  const AddEntryScreen({super.key, required this.account});

  /// The Account the Expense is paid from at first; the user can pick any
  /// other. The amount is in the chosen Account's currency.
  final Account account;

  @override
  ConsumerState<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends ConsumerState<AddEntryScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _received = TextEditingController();
  final _fee = TextEditingController();
  _Kind _kind = _Kind.expense;

  /// Where the money is paid from, or arrives (Income, Refund), or leaves a
  /// Transfer. Ignored by a Transfer from External.
  late Account _account = widget.account;
  Account? _toAccount;

  /// The side of a Transfer that is External, if any. One field, so both
  /// sides can never be External.
  _Side? _external;
  bool get _fromExternal => _external == _Side.from;

  /// The Expense a Refund is linked to, if any.
  ExpenseSummary? _linked;
  String? _categoryId;
  Set<String> _tagIds = {};

  /// A rate the user typed, and the currency and day it was typed for: it
  /// stops applying when either changes.
  Rate? _typedRate;
  String? _typedFor;

  bool _saving = false;
  late DateTime _paidDate = ref.read(clockProvider)();

  @override
  void dispose() {
    _amount.dispose();
    _received.dispose();
    _fee.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Checked here as well as on the button: a second tap can arrive before
    // the disabled button is drawn.
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(entriesRepositoryProvider);
    final accounts = ref.read(balancesProvider).value ?? [];
    final to = _kind == _Kind.exchange ? _exchangeTo(accounts) : _to(accounts);
    final from = _fromExternal ? null : _account;
    final currency = _currency(to);
    final amount = Money.tryParse(_amount.text, currency)!;
    final day = CalendarDay.of(_paidDate);
    final home = ref.read(settingsProvider).value?.defaultCurrency;
    // The validator has accepted whatever is typed as the Fee, so a typed one
    // is never null here and is never dropped.
    final fee = _kind == _Kind.exchange && _fee.text.trim().isNotEmpty
        ? _feeAmount(currency)!
        : null;
    // Only a rate the user typed is passed on; otherwise the repository uses
    // the rate it fetched for this day, which the form is showing.
    final typed = _typedFor == _rateKey(currency, day) && home != null
        ? DayRate(_typedRate!, home, RateKind.manual)
        : null;
    final saved = await saveOrShowError(
      context,
      () => switch (_kind) {
        _Kind.expense => repo.logExpense(
          accountId: _account.id,
          amount: amount,
          categoryId: _categoryId!,
          paidDate: day,
          dayRate: typed,
          tagIds: _tagIds,
        ),
        _Kind.income => repo.logIncome(
          accountId: _account.id,
          amount: amount,
          paidDate: day,
          dayRate: typed,
          tagIds: _tagIds,
        ),
        _Kind.refund => repo.logRefund(
          accountId: _account.id,
          amount: amount,
          paidDate: day,
          refundOfEntryId: _linked?.id,
          categoryId: _linked == null ? _categoryId : null,
          dayRate: typed,
          tagIds: _tagIds,
        ),
        _Kind.exchange => repo.logExchange(
          fromAccountId: _account.id,
          toAccountId: to!.id,
          sent: amount,
          received: Money.tryParse(_received.text, to.currency)!,
          paidDate: day,
          fee: fee,
          // Typed for the Fee: the Exchange itself needs no rate.
          feeRate: typed,
          tagIds: _tagIds,
        ),
        // Into a Credit Card it is a Card Payment (ADR 0016).
        _Kind.transfer when to?.type == AccountType.creditCard =>
          repo.logCardPayment(
            cardId: to!.id,
            fromAccountId: from?.id,
            amount: amount,
            paidDate: day,
            dayRate: typed,
            tagIds: _tagIds,
          ),
        _Kind.transfer => repo.logTransfer(
          fromAccountId: from?.id,
          toAccountId: to?.id,
          amount: amount,
          paidDate: day,
          dayRate: typed,
          tagIds: _tagIds,
        ),
      },
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  /// A Transfer's destination: External (null), or the chosen Account, or
  /// the first one it can go to.
  Account? _to(List<AccountBalance> accounts) {
    if (_kind == _Kind.transfer && _external == _Side.to) return null;
    final options = _toOptions(accounts);
    return options.where((a) => a.id == _toAccount?.id).firstOrNull ??
        options.firstOrNull;
  }

  /// Accounts a Transfer can go to (not the source, and in its currency), or
  /// an Exchange (in another currency).
  List<Account> _toOptions(List<AccountBalance> accounts) => [
    for (final b in accounts)
      if (_kind == _Kind.exchange
          ? b.account.currency != _account.currency
          : _fromExternal ||
                (b.account.id != _account.id &&
                    b.account.currency == _account.currency))
        b.account,
    // An Exchange's destination that is a new wallet, not yet saved.
    if (_kind == _Kind.exchange &&
        _toAccount != null &&
        _toAccount!.currency != _account.currency &&
        !accounts.any((b) => b.account.id == _toAccount!.id))
      _toAccount!,
  ];

  /// An Exchange's destination: the chosen Account if it is in another
  /// currency than the source (it may be a new Cash Wallet that hasn't reached
  /// the list yet), or the first one it can go to.
  Account? _exchangeTo(List<AccountBalance> accounts) {
    final chosen = _toAccount;
    if (chosen != null && chosen.currency != _account.currency) {
      return _toOptions(accounts).where((a) => a.id == chosen.id).firstOrNull ??
          chosen;
    }
    return _toOptions(accounts).firstOrNull;
  }

  /// The Fee typed on an Exchange, in [currency]; null when none is typed or
  /// it isn't a valid amount (the field's validator reports that).
  Money? _feeAmount(String currency) => Money.tryParse(_fee.text, currency);

  /// Whether a Day's Rate is needed: for an Entry in a foreign currency, and
  /// for an Exchange's Fee in one. A Transfer between two Accounts nets to
  /// nothing, so needs none, and an Exchange carries its own rate.
  bool _needsRate(String? home, String currency, Money? fee) {
    if (home == null || currency == home) return false;
    return switch (_kind) {
      _Kind.exchange => fee != null,
      _Kind.transfer => _external != null,
      _ => true,
    };
  }

  static String _rateKey(String currency, CalendarDay day) => '$currency@$day';

  /// Picks any currency for the amount. The Entry is paid from its Cash
  /// Wallet, which is created on save if this is the first time the currency
  /// is used.
  Future<void> _pickCurrency({required bool received}) async {
    final code = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const CurrencySheet(),
    );
    if (code == null || !mounted) return;
    // Nothing is written here: the wallet is created when the Entry is saved.
    final wallet = await ref
        .read(accountsRepositoryProvider)
        .pendingCashWallet(code);
    if (!mounted) return;
    setState(() {
      if (received) {
        if (code != _account.currency) _toAccount = wallet;
      } else {
        _account = wallet;
        _linked = null;
      }
    });
  }

  Future<void> _typeRate(String currency, String home) async {
    final rate = await showDialog<Rate>(
      context: context,
      builder: (_) => _RateDialog(currency: currency, home: home),
    );
    if (rate == null) return;
    setState(() {
      _typedRate = rate;
      _typedFor = _rateKey(currency, CalendarDay.of(_paidDate));
    });
  }

  /// The currency of the amount: the Account's, or for a Transfer from
  /// External, the destination's.
  String _currency(Account? to) =>
      _kind == _Kind.transfer && _fromExternal && to != null
      ? to.currency
      : _account.currency;

  Future<void> _pickExpense(String currency) async {
    final categories = ref.read(categoriesProvider).value ?? [];
    final picked = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _ExpensePicker(currency: currency, categories: categories),
    );
    // A sheet closed by tapping outside picks nothing; "None" pops false.
    if (picked == null) return;
    setState(() => _linked = picked is ExpenseSummary ? picked : null);
  }

  Future<void> _pickTags() async {
    final picked = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TagPicker(selected: _tagIds),
    );
    if (picked != null) setState(() => _tagIds = picked);
  }

  Future<void> _addCategory() async {
    final id = await addCategoryDialog(context, ref);
    if (id != null && mounted) setState(() => _categoryId = id);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _paidDate = picked);
  }

  /// The Day's Rate row: the rate, whether it is old or typed, and what the
  /// amount comes to in the Default Currency. Tapping it types another rate.
  Widget _rateTile(
    BuildContext context,
    String currency,
    String home,
    bool loading,
    Money? amount,
    DayRate? rate,
  ) {
    final muted = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final converted = rate == null || amount == null
        ? null
        : rate.rate.convert(amount, home);
    return ListTile(
      key: const Key('dayRate'),
      title: Text(context.tr(_kind == _Kind.exchange ? 'feeRate' : 'dayRate')),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loading
                ? context.tr('rateLoading')
                : rate == null
                ? context.tr('rateMissing')
                : _rateLine(currency, rate.rate, home),
          ),
          if (rate?.kind == RateKind.stale)
            Text(context.tr('rateStale'), style: muted),
          if (rate?.kind == RateKind.manual)
            Text(context.tr('rateTyped'), style: muted),
          if (converted != null)
            Wrap(
              spacing: 6,
              children: [Text(context.tr('about')), MoneyText(converted)],
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _typeRate(currency, home),
    );
  }

  /// What an Exchange worked out to, once both amounts are typed.
  Widget _impliedTile(BuildContext context, Account? to, Money? sent) {
    final received = to == null
        ? null
        : Money.tryParse(_received.text, to.currency);
    return ListTile(
      key: const Key('impliedRate'),
      title: Text(context.tr('impliedRate')),
      subtitle: sent == null || received == null
          ? null
          : Text(
              _rateLine(
                sent.currency,
                Rate.implied(sent, received),
                received.currency,
              ),
            ),
    );
  }

  /// `1 USD = 54.2 EGP`, left to right in every language, in the phone's digits.
  String _rateLine(String from, Rate rate, String to) =>
      '$ltrIsolateStart${ref.digits('1')} $from = '
      '${ref.digits(rate.toString())} $to$ltrIsolateEnd';

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? [];
    _categoryId ??= categories.firstOrNull?.id;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final accounts = ref.watch(balancesProvider).value ?? [];
    final transfer = _kind == _Kind.transfer;
    final exchange = _kind == _Kind.exchange;
    final to = transfer
        ? _to(accounts)
        : exchange
        ? _exchangeTo(accounts)
        : null;
    final currency = _currency(to);
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final day = CalendarDay.of(_paidDate);
    // An Entry in a foreign currency is converted with its Day's Rate, and so
    // is an Exchange's Fee.
    final fee = exchange ? _feeAmount(currency) : null;
    final needsRate = _needsRate(home, currency, fee);
    final lookup = needsRate
        ? ref.watch(dayRateProvider((from: currency, to: home!, day: day)))
        : null;
    final typed = _typedFor == _rateKey(currency, day) ? _typedRate : null;
    final shownRate = !needsRate
        ? null
        : typed != null
        ? DayRate(typed, home!, RateKind.manual)
        : lookup?.value;
    final amountMoney = Money.tryParse(_amount.text, currency);
    final showCategories =
        _kind == _Kind.expense || (_kind == _Kind.refund && _linked == null);
    const noBorder = OutlineInputBorder(borderSide: BorderSide.none);

    Widget accountRow({
      required String? selectedId,
      required List<Account> choices,
      required ValueChanged<Account> onAccount,
      VoidCallback? onExternal,
    }) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final a in choices)
            AccountChip(
              icon: accountIcon(a.type),
              name: accountName(context, a),
              selected: a.id == selectedId,
              onPressed: () => onAccount(a),
            ),
          if (onExternal != null)
            AccountChip(
              icon: Icons.public,
              name: context.tr('external'),
              selected: selectedId == null,
              onPressed: onExternal,
            ),
        ],
      ),
    );

    // A wallet picked for a new currency isn't in the list until it is saved.
    final all = [
      for (final b in accounts) b.account,
      if (!accounts.any((b) => b.account.id == _account.id)) _account,
    ];
    final linked = _linked;
    final linkedCategory = linked == null
        ? null
        : _category(categories, linked.categoryId);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('addTitle.${_kind.name}'))),
      body: Form(
        key: _form,
        child: Column(
          children: [
            Expanded(
              // Not a lazy ListView: a field scrolled out of view must stay
              // built, or the Form would skip validating it.
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionCaption(context.tr(exchange ? 'sent' : 'amount')),
                    // The amount comes first, huge, after its currency, and
                    // left-to-right in every language.
                    Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        // Tapping it picks another currency (and its Cash
                        // Wallet). A Transfer's and an Exchange's currency
                        // comes from their Accounts.
                        if (transfer || exchange)
                          Chip(
                            label: Text(currency),
                            shape: const StadiumBorder(),
                          )
                        else
                          ActionChip(
                            key: const Key('currencyPill'),
                            label: Text(currency),
                            shape: const StadiumBorder(),
                            onPressed: () => _pickCurrency(received: false),
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _amount,
                            autofocus: true,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textDirection: TextDirection.ltr,
                            onChanged: (_) => setState(() {}),
                            style: theme.textTheme.displaySmall!.copyWith(
                              fontWeight: FontWeight.w300,
                            ),
                            decoration: InputDecoration(
                              hintText: ref.digits('0'),
                              hintStyle: muted,
                              border: noBorder,
                              enabledBorder: noBorder,
                              focusedBorder: noBorder,
                              errorBorder: noBorder,
                              focusedErrorBorder: noBorder,
                            ),
                            validator: (text) =>
                                Money.tryParse(text ?? '', currency) == null
                                ? context.tr('amountInvalid')
                                : null,
                          ),
                        ),
                      ],
                    ),
                    // Expense / Income / Refund / Transfer / Exchange. A Wrap, so
                    // all of them stay in view on a small phone at any text size.
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final kind in _Kind.values)
                          ChoiceChip(
                            key: Key('kind.${kind.name}'),
                            label: Text(context.tr('kind.${kind.name}')),
                            selected: _kind == kind,
                            showCheckmark: false,
                            onSelected: (_) => setState(() {
                              _kind = kind;
                              // An Exchange has no External side.
                              if (kind == _Kind.exchange) _external = null;
                            }),
                          ),
                      ],
                    ),
                    if (showCategories) ...[
                      SectionCaption(context.tr('category')),
                      // Blocks Save with a plain message when there is no
                      // Category to give the Expense or Refund.
                      FormField<String>(
                        validator: (_) => _categoryId == null
                            ? context.tr('categoryRequired')
                            : null,
                        builder: (field) => field.hasError
                            ? Text(
                                field.errorText!,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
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
                    if (!transfer && !exchange) ...[
                      SectionCaption(context.tr('account')),
                      accountRow(
                        selectedId: _account.id,
                        choices: all,
                        onAccount: (a) => setState(() {
                          _account = a;
                          // A Refund's Expense is in one currency.
                          if (_linked?.amount.currency != a.currency) {
                            _linked = null;
                          }
                        }),
                      ),
                    ] else ...[
                      SectionCaption(context.tr('from')),
                      accountRow(
                        selectedId: _fromExternal ? null : _account.id,
                        choices: all,
                        onAccount: (a) => setState(() {
                          _account = a;
                          if (_fromExternal) _external = null;
                        }),
                        onExternal: exchange
                            ? null
                            : () => setState(() => _external = _Side.from),
                      ),
                      SectionCaption(context.tr('to')),
                      accountRow(
                        selectedId: to?.id,
                        choices: _toOptions(accounts),
                        onAccount: (a) => setState(() {
                          _toAccount = a;
                          if (_external == _Side.to) _external = null;
                        }),
                        // Not External to External, and never in an Exchange.
                        onExternal: _fromExternal || exchange
                            ? null
                            : () => setState(() => _external = _Side.to),
                      ),
                      if (exchange) ...[
                        SectionCaption(context.tr('received')),
                        Row(
                          textDirection: TextDirection.ltr,
                          children: [
                            ActionChip(
                              key: const Key('receivedCurrencyPill'),
                              label: Text(
                                to?.currency ?? context.tr('chooseCurrency'),
                              ),
                              shape: const StadiumBorder(),
                              onPressed: () => _pickCurrency(received: true),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                key: const Key('received'),
                                controller: _received,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                textDirection: TextDirection.ltr,
                                onChanged: (_) => setState(() {}),
                                style: theme.textTheme.titleLarge,
                                validator: (text) => to == null
                                    ? context.tr('chooseCurrency')
                                    : Money.tryParse(text ?? '', to.currency) ==
                                          null
                                    ? context.tr('amountInvalid')
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        SectionCaption(context.tr('fee')),
                        TextFormField(
                          key: const Key('fee'),
                          controller: _fee,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            prefixText: '$currency ',
                            hintText: ref.digits('0'),
                          ),
                          validator: (text) =>
                              (text ?? '').trim().isEmpty ||
                                  Money.tryParse(text!, currency) != null
                              ? null
                              : context.tr('amountInvalid'),
                        ),
                      ],
                    ],
                    // Blocks Save when a foreign Entry has no rate yet.
                    FormField<String>(
                      validator: (_) => needsRate && shownRate == null
                          ? context.tr('rateRequired')
                          : null,
                      builder: (field) => field.hasError
                          ? Text(
                              field.errorText!,
                              style: TextStyle(color: theme.colorScheme.error),
                            )
                          : const SizedBox.shrink(),
                    ),
                    SectionCaption(context.tr('details')),
                    InsetGroupedRows(
                      children: [
                        ListTile(
                          key: const Key('tags'),
                          title: Text(context.tr('tags')),
                          subtitle: Text(
                            tagNames(
                              context,
                              ref.watch(tagsProvider).value ?? [],
                              _tagIds,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _pickTags,
                        ),
                        if (_kind == _Kind.refund)
                          ListTile(
                            title: Text(context.tr('refundOf')),
                            subtitle: linked == null
                                ? Text(context.tr('noLinkedExpense'))
                                : Wrap(
                                    spacing: 8,
                                    children: [
                                      Text(
                                        categoryLabel(context, linkedCategory!),
                                      ),
                                      MoneyText(linked.amount),
                                    ],
                                  ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _pickExpense(currency),
                          ),
                        if (needsRate)
                          _rateTile(
                            context,
                            currency,
                            home!,
                            lookup!.isLoading && typed == null,
                            exchange ? fee : amountMoney,
                            shownRate,
                          ),
                        if (exchange) _impliedTile(context, to, amountMoney),
                        ListTile(
                          title: Text(context.tr('paidDate')),
                          trailing: Text(
                            formatDay(
                              _paidDate,
                              Localizations.localeOf(context).toLanguageTag(),
                              arabicIndicDigits: ref.arabicIndic,
                            ),
                            style: muted,
                          ),
                          onTap: _pickDate,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            // Save stays in view, above the keyboard.
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(context.tr('save')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Category _category(List<Category> categories, String id) =>
    categories.firstWhere((c) => c.id == id);

/// A bottom sheet of the latest Expenses to link a Refund to. It pops the
/// Expense picked, or false for "None".
class _ExpensePicker extends ConsumerWidget {
  const _ExpensePicker({required this.currency, required this.categories});

  final String currency;
  final List<Category> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(recentExpensesProvider(currency)).value ?? [];
    final locale = Localizations.localeOf(context).toLanguageTag();
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(context.tr('noLinkedExpense')),
            onTap: () => Navigator.of(context).pop(false),
          ),
          if (expenses.isEmpty) ListTile(title: Text(context.tr('noExpenses'))),
          for (final e in expenses) _expenseRow(context, ref, e, locale),
        ],
      ),
    );
  }

  Widget _expenseRow(
    BuildContext context,
    WidgetRef ref,
    ExpenseSummary e,
    String locale,
  ) {
    final category = _category(categories, e.categoryId);
    final day = formatDay(
      DateTime(e.paidDate.year, e.paidDate.month, e.paidDate.day),
      locale,
      arabicIndicDigits: ref.arabicIndic,
    );
    return InkWell(
      onTap: () => Navigator.of(context).pop(e),
      child: EntryRow(
        category: category.builtIn,
        title: '${categoryLabel(context, category)} \u00b7 $day',
        amount: e.amount,
      ),
    );
  }
}

/// Asks for a rate: how many of [home] one [currency] buys.
class _RateDialog extends StatefulWidget {
  const _RateDialog({required this.currency, required this.home});

  final String currency;
  final String home;

  @override
  State<_RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<_RateDialog> {
  final _text = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _ok() {
    final rate = Rate.tryParse(_text.text);
    if (rate == null) {
      setState(() => _invalid = true);
    } else {
      Navigator.of(context).pop(rate);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.tr('typeRate')),
    content: TextField(
      key: const Key('rateField'),
      controller: _text,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        prefixText: '1 ${widget.currency} = ',
        suffixText: ' ${widget.home}',
        errorText: _invalid ? context.tr('rateInvalid') : null,
      ),
      onSubmitted: (_) => _ok(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(context.tr('cancel')),
      ),
      TextButton(onPressed: _ok, child: Text(context.tr('ok'))),
    ],
  );
}
