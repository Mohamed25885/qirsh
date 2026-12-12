import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format_day.dart';
import '../../core/save_or_show_error.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import 'entries_providers.dart';

/// The simple Expense form: amount, Category and Paid Date.
class LogExpenseScreen extends ConsumerStatefulWidget {
  const LogExpenseScreen({super.key, required this.account});

  /// The Account the Expense is paid from; the amount is in its currency.
  final Account account;

  @override
  ConsumerState<LogExpenseScreen> createState() => _LogExpenseScreenState();
}

class _LogExpenseScreenState extends ConsumerState<LogExpenseScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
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
            accountId: widget.account.id,
            amount: Money.tryParse(_amount.text, widget.account.currency)!,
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
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('logExpense'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: context.tr('amount'),
                suffixText: widget.account.currency,
              ),
              validator: (text) =>
                  Money.tryParse(text ?? '', widget.account.currency) == null
                  ? context.tr('amountInvalid')
                  : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _categoryId,
              // Long Category names shrink instead of overflowing.
              isExpanded: true,
              decoration: InputDecoration(labelText: context.tr('category')),
              items: [
                for (final c in categories)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      context.tr('categoryName.${c.builtIn}'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) => setState(() => _categoryId = id),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(context.tr('paidDate')),
              subtitle: Text(
                formatDay(
                  _paidDate,
                  Localizations.localeOf(context).toLanguageTag(),
                ),
              ),
              onTap: _pickDate,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _categoryId == null || _saving ? null : _save,
              child: Text(context.tr('save')),
            ),
          ],
        ),
      ),
    );
  }
}
