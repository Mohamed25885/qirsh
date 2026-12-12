import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/entries_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../accounts/account_display.dart';
import 'entries_providers.dart';

/// What the form is adding. A Card Payment is a Transfer whose destination is
/// a Credit Card, so it has no kind of its own (ADR 0016).
enum _Kind { expense, income, refund, transfer }

/// A side of a Transfer.
enum _Side { from, to }

/// The Add Entry form (Add Expense in theme.md): the amount first, then the
/// kind of Entry (Expense, Income, Refund or Transfer), which titles the screen, the Category grid, the Account and
/// the Paid Date.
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
  bool _saving = false;
  late DateTime _paidDate = ref.read(clockProvider)();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Checked here as well as on the button: a second tap can arrive before
    // the disabled button is drawn.
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(entriesRepositoryProvider);
    final to = _to(ref.read(balancesProvider).value ?? []);
    final from = _fromExternal ? null : _account;
    final currency = _currency(to);
    final amount = Money.tryParse(_amount.text, currency)!;
    final day = CalendarDay.of(_paidDate);
    final saved = await saveOrShowError(
      context,
      () => switch (_kind) {
        _Kind.expense => repo.logExpense(
          accountId: _account.id,
          amount: amount,
          categoryId: _categoryId!,
          paidDate: day,
        ),
        _Kind.income => repo.logIncome(
          accountId: _account.id,
          amount: amount,
          paidDate: day,
        ),
        _Kind.refund => repo.logRefund(
          accountId: _account.id,
          amount: amount,
          paidDate: day,
          refundOfEntryId: _linked?.id,
          categoryId: _linked == null ? _categoryId : null,
        ),
        // Into a Credit Card it is a Card Payment (ADR 0016).
        _Kind.transfer when to?.type == AccountType.creditCard =>
          repo.logCardPayment(
            cardId: to!.id,
            fromAccountId: from?.id,
            amount: amount,
            paidDate: day,
          ),
        _Kind.transfer => repo.logTransfer(
          fromAccountId: from?.id,
          toAccountId: to?.id,
          amount: amount,
          paidDate: day,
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
    if (_external == _Side.to) return null;
    final options = _toOptions(accounts);
    return options.where((a) => a.id == _toAccount?.id).firstOrNull ??
        options.firstOrNull;
  }

  /// Accounts a Transfer can go to: not the source, and in its currency.
  List<Account> _toOptions(List<AccountBalance> accounts) => [
    for (final b in accounts)
      if (_fromExternal ||
          (b.account.id != _account.id &&
              b.account.currency == _account.currency))
        b.account,
  ];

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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _paidDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? [];
    _categoryId ??= categories.firstOrNull?.id;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final accounts = ref.watch(balancesProvider).value ?? [];
    final transfer = _kind == _Kind.transfer;
    final to = transfer ? _to(accounts) : null;
    final currency = _currency(to);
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

    final all = [for (final b in accounts) b.account];
    final linked = _linked;
    final linkedCategory = linked == null
        ? null
        : _builtIn(categories, linked.categoryId);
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
                    SectionCaption(context.tr('amount')),
                    // The amount comes first, huge, after its currency, and
                    // left-to-right in every language.
                    Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        Chip(
                          label: Text(currency),
                          shape: const StadiumBorder(),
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
                    // Expense / Income / Refund / Transfer. A Wrap, so all
                    // four stay in view on a small phone at any text size.
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final kind in _Kind.values)
                          ChoiceChip(
                            key: Key('kind.${kind.name}'),
                            label: Text(context.tr('kind.${kind.name}')),
                            selected: _kind == kind,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _kind = kind),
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
                        categories: [for (final c in categories) c.builtIn!],
                        selected: categories
                            .where((c) => c.id == _categoryId)
                            .firstOrNull
                            ?.builtIn,
                        onSelected: (key) => setState(
                          () => _categoryId = categories
                              .firstWhere((c) => c.builtIn == key)
                              .id,
                        ),
                      ),
                    ],
                    if (!transfer) ...[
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
                        onExternal: () =>
                            setState(() => _external = _Side.from),
                      ),
                      SectionCaption(context.tr('to')),
                      accountRow(
                        selectedId: to?.id,
                        choices: _toOptions(accounts),
                        onAccount: (a) => setState(() {
                          _toAccount = a;
                          if (_external == _Side.to) _external = null;
                        }),
                        // Not External to External.
                        onExternal: _fromExternal
                            ? null
                            : () => setState(() => _external = _Side.to),
                      ),
                    ],
                    SectionCaption(context.tr('details')),
                    InsetGroupedRows(
                      children: [
                        if (_kind == _Kind.refund)
                          ListTile(
                            title: Text(context.tr('refundOf')),
                            subtitle: linked == null
                                ? Text(context.tr('noLinkedExpense'))
                                : Wrap(
                                    spacing: 8,
                                    children: [
                                      Text(
                                        context.tr(
                                          'categoryName.$linkedCategory',
                                        ),
                                      ),
                                      MoneyText(linked.amount),
                                    ],
                                  ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _pickExpense(currency),
                          ),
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

String _builtIn(List<Category> categories, String id) =>
    categories.firstWhere((c) => c.id == id).builtIn!;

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
    final category = _builtIn(categories, e.categoryId);
    final day = formatDay(
      DateTime(e.paidDate.year, e.paidDate.month, e.paidDate.day),
      locale,
      arabicIndicDigits: ref.arabicIndic,
    );
    return InkWell(
      onTap: () => Navigator.of(context).pop(e),
      child: EntryRow(
        category: category,
        title: '${context.tr('categoryName.$category')} \u00b7 $day',
        amount: e.amount,
      ),
    );
  }
}
