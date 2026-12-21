import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/digits.dart';
import '../../core/number_marks.dart';
import '../../core/format_day.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/account_field_row.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/snackbars.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry.dart';
import '../../domain/recurrence.dart';
import '../../domain/recurring_rule.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../reminders/reminder_permission.dart';
import 'delete_rule.dart';

/// Adds a Recurring Rule (ADR 0023), or, given [rule], edits it with every
/// field prefilled and a bin to delete it: Expense or Income (salary), a name, the
/// amount (fixed or an estimate), the Account, the Category of an Expense, how
/// often, from when, and how long before to remind. Saving also makes any
/// occurrence already due, and, when a reminder is wanted, asks the phone's
/// permission to show it (ADR 0024).
class RecurringRuleForm extends ConsumerStatefulWidget {
  const RecurringRuleForm({super.key, this.rule});

  /// The rule to edit; null adds one.
  final RecurringRule? rule;

  @override
  ConsumerState<RecurringRuleForm> createState() => _RecurringRuleFormState();
}

class _RecurringRuleFormState extends ConsumerState<RecurringRuleForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _amount = HeroAmountController();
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
  void initState() {
    super.initState();
    final r = widget.rule;
    if (r == null) return;
    _name.text = r.name;
    _amount.text = ref.amountText(r.amount);
    _every.text = '${r.recurrence.every}';
    _kind = r.kind;
    _unit = r.recurrence.unit;
    _estimated = r.estimated;
    _accountId = r.accountId;
    _categoryId = r.categoryId;
    _remind = r.remindDaysBefore;
    _start = DateTime(r.start.year, r.start.month, r.start.day);
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _every.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final picked = await showMotionDatePicker(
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
    final today = CalendarDay.of(ref.read(clockProvider)());
    var discarded = 0;
    final messenger = ScaffoldMessenger.of(context);
    final saved = await saveOrShowError(context, () async {
      final draft = RecurringRule.draft(
        kind: _kind,
        name: _name.text,
        accountId: _accountId!,
        amount: ref.parseMoney(_amount.text, currency)!,
        categoryId: _kind == EntryType.expense ? _categoryId : null,
        recurrence: Recurrence(_unit, parseWholeNumber(_every.text)!),
        start: CalendarDay.of(_start),
        estimated: _estimated,
        remindDaysBefore: _remind,
      );
      if (widget.rule case final rule?) {
        discarded = await repo.update(rule.id, draft, today);
      } else {
        await repo.add(draft);
        // What is already due appears in the Inbox now, not at the next start.
        await repo.generateDue(today);
      }
    });
    if (!mounted) return;
    if (!saved) {
      setState(() => _saving = false);
      return;
    }
    // Asked only now, because the user wants a reminder. A "no" doesn't undo
    // the rule: it says Reminders are off (ADR 0024).
    // An edit that had to discard a Pending one says so (ADR 0023).
    if (discarded > 0) {
      showInfoSnackbar(
        messenger,
        ref.digits(context.plural('ruleEditDiscarded', discarded)),
      );
    }
    if (_remind != null) await askToRemindOnce(context, ref);
    if (mounted) Navigator.of(context).pop();
  }

  /// Opens the AccountSheet for the rule's Account.
  Future<void> _pickAccount(List<AccountBalance> accounts) async {
    final entries = [
      for (final b in accounts)
        AccountSheetEntry(account: b.account, balance: b.balance),
    ];
    final picked = await showAccountSheet(
      context,
      entries: entries,
      selectedId: _accountId,
    );
    if (picked == null || picked.isEmpty) return;
    if (!mounted) return;
    setState(() => _accountId = picked);
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(balancesProvider).value ?? [];
    final categories = ref.watch(categoriesProvider).value ?? [];
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final homeWallets = accounts
        .where(
          (b) =>
              b.account.type == AccountType.cashWallet &&
              b.account.currency == home,
        )
        .toList();
    _accountId ??=
        (homeWallets.where((b) => b.account.isDefault).firstOrNull ??
                homeWallets.firstOrNull)
            ?.account
            .id ??
        accounts.firstOrNull?.account.id;
    _categoryId ??= categories.firstOrNull?.id;
    final chosen = accounts
        .where((b) => b.account.id == _accountId)
        .firstOrNull;
    final account = chosen?.account;
    final currency = account?.currency ?? home ?? 'EGP';
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(
            widget.rule == null ? 'addRecurringRule' : 'editRecurringRule',
          ),
        ),
        actions: [
          if (widget.rule case final rule?)
            DeleteBinButton(
              onPressed: () async {
                if (await deleteRule(context, ref, rule) && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
        ],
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
                      // No AMOUNT caption: the canvas starts with the amount.
                      HeroAmountField(
                        key: const Key('amount'),
                        controller: _amount,
                        currency: currency,
                        hintText: ref.digits('0'),
                      ),
                      const SizedBox(height: 12),
                      ChipRow(
                        inset: 16,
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
                      CaptionedField(
                        caption: context.tr('ruleName'),
                        child: TextFormField(
                          key: const Key('ruleName'),
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          validator: (t) => (t ?? '').trim().isEmpty
                              ? context.tr('ruleNameRequired')
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InsetGroupedRows(
                        children: [
                          ToggleRow(
                            key: const Key('estimated'),
                            title: context.tr('estimatedAmount'),
                            value: _estimated,
                            onChanged: (v) => setState(() => _estimated = v),
                          ),
                        ],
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
                      if (chosen != null)
                        AccountFieldRow(
                          key: const Key('accountField'),
                          caption: context.tr('account'),
                          icon: accountIcon(chosen.account.type),
                          name: accountPickerName(context, chosen.account),
                          balance: chosen.balance,
                          owed: chosen.account.type.owesBelowZero,
                          warn: chosen.account.type.warnsBelowZero(
                            chosen.balance,
                          ),
                          onTap: () => _pickAccount(accounts),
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
                              textAlign: numberAlign(context),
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
                                    label: Text(
                                      context.tr('unit.${unit.name}'),
                                    ),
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
                      ChipRow(
                        inset: 16,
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
                          NavRow(
                            title: context.tr('startDate'),
                            value: formatDay(
                              _start,
                              locale,
                              arabicIndicDigits: ref.arabicIndic,
                            ),
                            chevron: false,
                            onTap: _pickStart,
                          ),
                        ],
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
                child: PillButton(
                  key: const Key('saveRule'),
                  label: context.tr('save'),
                  onPressed: _saving || account == null
                      ? null
                      : () => _save(accounts, currency),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
