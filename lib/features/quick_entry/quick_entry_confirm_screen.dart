import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/quick_entry_parser.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';

/// The quick confirm step of quick entry: what the parser read, with the
/// Category changeable. Save records a Confirmed Expense and cancelling
/// records nothing (ADR 0021). Pops true when it saved.
///
/// // shortcut: no field for the Paid Date, the Account or a typed Day's
/// Rate here, until real use asks for them; the full form has them.
class QuickEntryConfirmScreen extends ConsumerStatefulWidget {
  const QuickEntryConfirmScreen({super.key, required this.parsed});

  final ParsedExpense parsed;

  @override
  ConsumerState<QuickEntryConfirmScreen> createState() => _ConfirmState();
}

class _ConfirmState extends ConsumerState<QuickEntryConfirmScreen> {
  late String _categoryId = widget.parsed.categoryId;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final p = widget.parsed;
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(entriesRepositoryProvider)
          .logExpense(
            accountId:
                p.accountId ??
                AccountsRepository.cashWalletId(p.amount.currency),
            amount: p.amount,
            categoryId: _categoryId,
            paidDate: p.paidDate,
          ),
    );
    if (!saved) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    // The Expense is saved either way: a rule that can't be kept only means
    // the correction isn't suggested next time.
    final keyword = p.keyword;
    if (keyword != null && _categoryId != p.categoryId) {
      try {
        await ref
            .read(categoryRulesRepositoryProvider)
            .remember(keyword, _categoryId);
      } catch (error) {
        debugPrint('Category rule not kept: $error');
      }
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.parsed;
    final categories = ref.watch(categoriesProvider).value ?? [];
    final accounts = ref.watch(balancesProvider).value ?? [];
    final account = accounts.where((b) => b.account.id == p.accountId);
    final accountLabel = account.isNotEmpty
        ? account.first.account.name ?? ''
        : '${context.tr('cashWallet')} · ${p.amount.currency}';
    final day = DateTime(p.paidDate.year, p.paidDate.month, p.paidDate.day);
    final label = Theme.of(context).textTheme.bodyLarge!
        .copyWith(fontWeight: FontWeight.w600);

    Widget row(String name, String value) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(child: Text(name, style: label)),
          const SizedBox(width: 12),
          Flexible(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('confirmExpense'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const SizedBox(height: 16),
          MoneyText(p.amount, hero: true),
          SectionCaption(context.tr('category')),
          CategoryGrid(
            categories: [
              for (final c in categories) categoryChoice(context, c),
            ],
            selected: _categoryId,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 8),
          InsetGroupedRows(
            children: [
              row(context.tr('account'), accountLabel),
              row(
                context.tr('paidDate'),
                formatDay(
                  day,
                  Localizations.localeOf(context).toLanguageTag(),
                  arabicIndicDigits: ref.arabicIndic,
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              TextButton(
                onPressed: _saving
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: Text(context.tr('cancel')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(context.tr('save')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
