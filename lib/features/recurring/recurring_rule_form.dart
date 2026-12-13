import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry.dart';
import '../../domain/money.dart';
import '../../domain/recurrence.dart';
import '../../domain/recurring_rule.dart';
import '../accounts/account_display.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../reminders/reminders_providers.dart';

/// Adds a Recurring Rule (ADR 0023): Expense or Income (salary), a name, the
/// amount (fixed or an estimate), the Account, the Category of an Expense, how
/// often, from when, and how long before to remind. Saving also makes any
/// occurrence already due, and, when a reminder is wanted, asks the phone's
/// permission to show it (ADR 0024).
class RecurringRuleForm extends ConsumerStatefulWidget {
  const RecurringRuleForm({super.key});

  @override
  ConsumerState<RecurringRuleForm> createState() => _RecurringRuleFormState();
}

class _RecurringRuleFormState extends ConsumerState<RecurringRuleForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _every = TextEditingController(text: '1');
  EntryType _kind = EntryType.expense;
  RecurrenceUnit _unit = RecurrenceUnit.months;
  bool _estimated = false;
  String? _accountId;
  String? _categoryId;
  int? _remind = 1;
  late DateTime _start = ref.read(clockProvider)();
  bool _saving = false;

  /// What "N days before" can be.
  static const _remindChoices = [null, 0, 1, 3, 7];

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _every.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _save(List<AccountBalance> accounts, String currency) async {
    // Checked here as well as on the button: a second tap can arrive first.
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(recurringRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final off = context.tr('remindersOff');
    final today = CalendarDay.of(ref.read(clockProvider)());
    final saved = await saveOrShowError(context, () async {
      await repo.add(
        RecurringRule.draft(
          kind: _kind,
          name: _name.text,
          accountId: _accountId!,
          amount: Money.tryParse(_amount.text, currency)!,
          categoryId: _kind == EntryType.expense ? _categoryId : null,
          recurrence: Recurrence(_unit, parseWholeNumber(_every.text)!),
          start: CalendarDay.of(_start),
          estimated: _estimated,
          remindDaysBefore: _remind,
        ),
      );
      // What is already due appears in the Inbox now, not at the next start.
      await repo.generateDue(today);
    });
    if (!mounted) return;
    if (!saved) {
      setState(() => _saving = false);
      return;
    }
    if (_remind != null) {
      // Asked only now, because the user wants a reminder. A "no" doesn't
      // undo the rule: it says Reminders are off (ADR 0024).
      final granted = await ref
          .read(reminderSchedulerProvider)
          .requestPermission()
          .catchError((Object _) => false);
      if (!granted) messenger.showSnackBar(SnackBar(content: Text(off)));
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts = ref.watch(balancesProvider).value ?? [];
    final categories = ref.watch(categoriesProvider).value ?? [];
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    _accountId ??=
        accounts
            .where(
              (b) =>
                  b.account.id == AccountsRepository.cashWalletId(home ?? ''),
            )
            .firstOrNull
            ?.account
            .id ??
        accounts.firstOrNull?.account.id;
    _categoryId ??= categories.firstOrNull?.id;
    final account = accounts
        .where((b) => b.account.id == _accountId)
        .firstOrNull
        ?.account;
    final currency = account?.currency ?? home ?? 'EGP';
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('addRecurringRule'))),
      body: Form(
        key: _form,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionCaption(context.tr('amount')),
                    Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        Chip(
                          label: Text(currency),
                          shape: const StadiumBorder(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: HeroAmountField(
                            key: const Key('amount'),
                            controller: _amount,
                            currency: currency,
                            hintText: ref.digits('0'),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final kind in [
                          EntryType.expense,
                          EntryType.income,
                        ])
                          ChoiceChip(
                            key: Key('kind.${kind.name}'),
                            label: Text(context.tr('kind.${kind.name}')),
                            selected: _kind == kind,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _kind = kind),
                          ),
                      ],
                    ),
                    SectionCaption(context.tr('ruleName')),
                    TextFormField(
                      key: const Key('ruleName'),
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      validator: (t) => (t ?? '').trim().isEmpty
                          ? context.tr('ruleNameRequired')
                          : null,
                    ),
                    SwitchListTile(
                      key: const Key('estimated'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('estimatedAmount')),
                      value: _estimated,
                      onChanged: (v) => setState(() => _estimated = v),
                    ),
                    if (_kind == EntryType.expense) ...[
                      SectionCaption(context.tr('category')),
                      CategoryGrid(
                        categories: [
                          for (final c in categories)
                            categoryChoice(context, c),
                        ],
                        selected: _categoryId,
                        onSelected: (id) => setState(() => _categoryId = id),
                      ),
                    ],
                    SectionCaption(context.tr('account')),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final b in accounts)
                            AccountChip(
                              icon: accountIcon(b.account.type),
                              name: accountName(context, b.account),
                              selected: b.account.id == _accountId,
                              onPressed: () =>
                                  setState(() => _accountId = b.account.id),
                            ),
                        ],
                      ),
                    ),
                    SectionCaption(context.tr('every')),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 72,
                          child: TextFormField(
                            key: const Key('every'),
                            controller: _every,
                            keyboardType: TextInputType.number,
                            textDirection: TextDirection.ltr,
                            validator: (t) {
                              final n = parseWholeNumber(t ?? '');
                              return n == null || n < 1 || n > 999
                                  ? context.tr('everyInvalid')
                                  : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            children: [
                              for (final unit in RecurrenceUnit.values)
                                ChoiceChip(
                                  key: Key('unit.${unit.name}'),
                                  label: Text(context.tr('unit.${unit.name}')),
                                  selected: _unit == unit,
                                  showCheckmark: false,
                                  onSelected: (_) =>
                                      setState(() => _unit = unit),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SectionCaption(context.tr('remindMe')),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final days in _remindChoices)
                          ChoiceChip(
                            key: Key('remind.${days ?? 'off'}'),
                            label: Text(switch (days) {
                              null => context.tr('remindOff'),
                              0 => context.tr('remindOnDay'),
                              1 => context.tr('remindDayBefore'),
                              final n => context.tr(
                                'remindDaysBefore',
                                args: [ref.digits('$n')],
                              ),
                            }),
                            selected: _remind == days,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _remind = days),
                          ),
                      ],
                    ),
                    SectionCaption(context.tr('details')),
                    InsetGroupedRows(
                      children: [
                        ListTile(
                          title: Text(context.tr('startDate')),
                          trailing: Text(
                            formatDay(
                              _start,
                              locale,
                              arabicIndicDigits: ref.arabicIndic,
                            ),
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          onTap: _pickStart,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(
                  key: const Key('saveRule'),
                  onPressed: _saving || account == null
                      ? null
                      : () => _save(accounts, currency),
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
