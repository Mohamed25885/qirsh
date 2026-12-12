import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../accounts/account_display.dart';
import 'entries_providers.dart';

/// The simple Expense form, laid out as theme.md's Add Expense: the amount
/// first, then the Category grid, the Account and the Paid Date.
class LogExpenseScreen extends ConsumerStatefulWidget {
  const LogExpenseScreen({super.key, required this.account});

  /// The Account the Expense is paid from at first; the user can pick any
  /// other. The amount is in the chosen Account's currency.
  final Account account;

  @override
  ConsumerState<LogExpenseScreen> createState() => _LogExpenseScreenState();
}

class _LogExpenseScreenState extends ConsumerState<LogExpenseScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  late Account _account = widget.account;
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
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(entriesRepositoryProvider)
          .logExpense(
            accountId: _account.id,
            amount: Money.tryParse(_amount.text, _account.currency)!,
            categoryId: _categoryId!,
            paidDate: CalendarDay.of(_paidDate),
          ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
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
    final currency = _account.currency;
    final accounts = ref.watch(balancesProvider).value ?? [];
    const noBorder = OutlineInputBorder(borderSide: BorderSide.none);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('logExpense'))),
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
                    SectionCaption(context.tr('category')),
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
                    SectionCaption(context.tr('account')),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final b in accounts)
                            AccountChip(
                              icon: accountIcon(b.account.type),
                              name: accountName(context, b.account),
                              selected: b.account.id == _account.id,
                              onPressed: () =>
                                  setState(() => _account = b.account),
                            ),
                        ],
                      ),
                    ),
                    SectionCaption(context.tr('details')),
                    InsetGroupedRows(
                      children: [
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
                  onPressed: _categoryId == null || _saving ? null : _save,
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
