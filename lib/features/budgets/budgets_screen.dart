import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/theme.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/projected_bar.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/budget.dart';
import '../../domain/money.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import 'budgets_providers.dart';
import 'limit_row.dart';

/// Opens the Budgets screen (canvas row 10 `BudgetSet`, `BudgetEmpty`,
/// `LimitEdit`).
void openBudgets(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const BudgetsScreen()));

/// Budgets: this month's Monthly Budget, the Category Limits and the Tag
/// Limits (ADR 0037).
class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = ref.watch(currentMonthDayProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final monthName = DateFormat.MMMM(locale).format(
      DateTime(today.year, today.month),
    );
    final currency = ref.watch(settingsProvider).value?.defaultCurrency;
    final budgetRow = ref.watch(monthlyBudgetProvider).value;
    final spend = ref.watch(monthSpendProvider).value;
    final limitRows = ref.watch(limitRowsProvider);
    final budget = budgetRow == null || currency == null
        ? null
        : Money(budgetRow.amount, budgetRow.currency);
    final subtitle = context.tr('budgetsHomeMonth', args: [monthName]);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.tr('budgets')),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall!.copyWith(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: budget == null && limitRows.isEmpty
          ? _BudgetEmpty(
              onBudget: () => showMonthlyBudgetSheet(context),
              onCategoryLimit: () => showLimitEditSheet(context),
            )
          : _BudgetFilled(
              budget: budget,
              spend: spend,
              currency: currency ?? 'EGP',
              monthName: monthName,
              rows: limitRows,
              onEditBudget: () => showMonthlyBudgetSheet(
                context,
                budget: budgetRow,
              ),
              onAddLimit: (kind) =>
                  showLimitEditSheet(context, kind: kind),
              onEditLimit: (data) {
                final limit = _limitRowFor(ref, data);
                if (limit != null) showLimitEditSheet(context, limit: limit);
              },
            ),
    );
  }
}

Limit? _limitRowFor(WidgetRef ref, LimitRowData data) {
  final limits = ref.read(limitsProvider).value ?? const <Limit>[];
  return limits
      .where((l) => l.kind == data.kind && l.targetId == data.targetId)
      .firstOrNull;
}

class _BudgetEmpty extends StatelessWidget {
  const _BudgetEmpty({required this.onBudget, required this.onCategoryLimit});

  final VoidCallback onBudget;
  final VoidCallback onCategoryLimit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 50, 28, 24),
            child: Column(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.secondaryContainer,
                  ),
                  child: Icon(
                    Icons.track_changes,
                    size: 42,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  context.tr('noBudgetYet'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall!.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr('noBudgetDesc'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontSize: 15,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PillButton(
                  key: const Key('setMonthlyBudget'),
                  label: context.tr('setMonthlyBudget'),
                  onPressed: onBudget,
                ),
                const SizedBox(height: 10),
                PillButton(
                  key: const Key('addCategoryLimit'),
                  kind: PillKind.outlined,
                  label: context.tr('addCategoryLimit'),
                  onPressed: onCategoryLimit,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BudgetFilled extends ConsumerWidget {
  const _BudgetFilled({
    required this.budget,
    required this.spend,
    required this.currency,
    required this.monthName,
    required this.rows,
    required this.onEditBudget,
    required this.onAddLimit,
    required this.onEditLimit,
  });

  final Money? budget;
  final BudgetSpend? spend;
  final String currency;
  final String monthName;
  final List<LimitRowData> rows;
  final VoidCallback onEditBudget;
  final void Function(LimitKind kind) onAddLimit;
  final void Function(LimitRowData data) onEditLimit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final tags = ref.watch(tagsProvider).value ?? const <Tag>[];
    final categoryRows = [
      for (final r in rows)
        if (r.kind == LimitKind.category) r,
    ];
    final tagRows = [
      for (final r in rows)
        if (r.kind == LimitKind.tag) r,
    ];
    final budgetValue = budget;
    final spent = spend?.confirmedOut ?? 0;
    final pending = spend?.pendingOut ?? 0;
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 12,
      color: scheme.onSurfaceVariant,
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        SectionCaption(context.tr('monthlyBudget')),
        if (budgetValue != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _MonthlyBudgetCard(
              budget: budgetValue,
              spent: spent,
              pending: pending,
              monthName: monthName,
              onEdit: onEditBudget,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PillButton(
              key: const Key('setMonthlyBudget'),
              kind: PillKind.outlined,
              label: context.tr('setMonthlyBudget'),
              onPressed: onEditBudget,
            ),
          ),
        SectionCaption(context.tr('sectionCategoryLimits')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: InsetGroupedRows(
            children: [
              for (final r in categoryRows)
                _limitRow(
                  context,
                  r: r,
                  category: categories
                      .where((c) => c.id == r.targetId)
                      .firstOrNull,
                  tag: null,
                  onTap: () => onEditLimit(r),
                ),
              _AddLimitRow(
                key: const Key('addCategoryLimit'),
                label: context.tr('addCategoryLimit'),
                onTap: () => onAddLimit(LimitKind.category),
              ),
            ],
          ),
        ),
        SectionCaption(context.tr('sectionTagLimits')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: InsetGroupedRows(
            children: [
              for (final r in tagRows)
                _limitRow(
                  context,
                  r: r,
                  category: null,
                  tag: tags.where((t) => t.id == r.targetId).firstOrNull,
                  onTap: () => onEditLimit(r),
                ),
              _AddLimitRow(
                key: const Key('addTagLimit'),
                label: context.tr('addTagLimit'),
                onTap: () => onAddLimit(LimitKind.tag),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Text(context.tr('limitsFootnote'), style: muted),
        ),
      ],
    );
  }

  Widget _limitRow(
    BuildContext context, {
    required LimitRowData r,
    required Category? category,
    required Tag? tag,
    required VoidCallback onTap,
  }) => LimitRow(
    kind: r.kind,
    category: category,
    tag: tag,
    limit: r.limit,
    spent: r.spent,
    pending: r.pending,
    onTap: onTap,
  );
}

class _AddLimitRow extends StatelessWidget {
  const _AddLimitRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.add, color: primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge!.copyWith(
                    color: primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthlyBudgetCard extends ConsumerWidget {
  const _MonthlyBudgetCard({
    required this.budget,
    required this.spent,
    required this.pending,
    required this.monthName,
    required this.onEdit,
  });

  final Money budget;
  final int spent;
  final int pending;
  final String monthName;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String fmt(int minor) => moneyShortLine(
      Money(minor, budget.currency),
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    final left = budget.minorUnits - spent;
    final over = left < 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: BigMoney(budget, size: 40)),
              InkWell(
                key: const Key('editBudget'),
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text(
                    context.tr('edit'),
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProjectedBar(
            confirmed: budget.minorUnits <= 0 ? 0 : spent / budget.minorUnits,
            projected: pending > 0 && budget.minorUnits > 0
                ? pending / budget.minorUnits
                : 0,
            height: 8,
            color: over ? scheme.error : null,
          ),
          const SizedBox(height: 10),
          Text.rich(
            key: const Key('budgetRemaining'),
            TextSpan(
              children: [
                TextSpan(
                  text: over
                      ? context.tr(
                          'budgetOver',
                          args: [fmt(-left)],
                        )
                      : context.tr('budgetLeft', args: [fmt(left)]),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: over ? scheme.error : scheme.onSurface,
                  ),
                ),
                const TextSpan(text: ' · '),
                TextSpan(
                  text: context.tr('budgetSpent', args: [fmt(spent)]),
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
            style: theme.textTheme.bodyMedium!.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(
              'budgetMonthNote',
              args: [monthName, budget.currency],
            ),
            style: theme.textTheme.bodySmall!.copyWith(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for this month's Monthly Budget, or edits it (canvas `LimitEdit`'s
/// sibling). Returns true when saved or removed.
Future<bool> showMonthlyBudgetSheet(
  BuildContext context, {
  MonthlyBudget? budget,
}) async =>
    await showQirshSheet<bool>(
      context,
      title: context.tr('monthlyBudget'),
      builder: (_) => _MonthlyBudgetSheet(budget: budget),
    ) ??
    false;

class _MonthlyBudgetSheet extends ConsumerStatefulWidget {
  const _MonthlyBudgetSheet({this.budget});

  final MonthlyBudget? budget;

  @override
  ConsumerState<_MonthlyBudgetSheet> createState() =>
      _MonthlyBudgetSheetState();
}

class _MonthlyBudgetSheetState extends ConsumerState<_MonthlyBudgetSheet> {
  late final _amount = TextEditingController(
    text: widget.budget == null
        ? ''
        : ref.amountText(
            Money(widget.budget!.amount, widget.budget!.currency),
          ),
  );
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save(Money amount) async {
    if (_saving) return;
    setState(() => _saving = true);
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(budgetsRepositoryProvider)
          .setMonthlyBudget(
            month: ref.read(currentMonthKeyProvider),
            amount: amount,
          ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(budgetsRepositoryProvider)
          .removeMonthlyBudget(ref.read(currentMonthKeyProvider)),
    );
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency =
        ref.watch(settingsProvider).value?.defaultCurrency ??
        widget.budget?.currency ??
        'EGP';
    final parsed = ref.parseMoney(_amount.text, currency);
    final invalid = _amount.text.trim().isNotEmpty && parsed == null;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      children: [
        const SizedBox(height: 4),
        CaptionedField(
          caption: context.tr('eachMonth'),
          child: AmountRestyler(
            controller: _amount,
            currency: currency,
            onRestyled: () => setState(() {}),
            child: TextFormField(
              key: const Key('budgetAmount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [ref.moneyFormatter(currency)],
              textDirection: TextDirection.ltr,
              textAlign: numberAlign(context),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: _currencyPrefix(context, currency),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
                hintText: ref.digits('0'),
                errorText: invalid ? context.tr('amountInvalid') : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        PillButton(
          key: const Key('saveBudget'),
          label: context.tr('save'),
          onPressed: parsed == null || _saving ? null : () => _save(parsed),
        ),
        if (widget.budget != null) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            key: const Key('removeBudget'),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _saving ? null : _remove,
            icon: const Icon(Icons.delete_outline),
            label: Text(context.tr('removeBudget')),
          ),
        ],
      ],
    );
  }
}

Widget _currencyPrefix(BuildContext context, String currency) => Padding(
  padding: const EdgeInsetsDirectional.only(start: 16, end: 6),
  child: Center(
    widthFactor: 1,
    child: Text(
      currency,
      style: Theme.of(context).textTheme.bodyLarge!.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  ),
);

/// Opens the Limit sheet: edit a Category or Tag Limit, or add one.
Future<void> showLimitEditSheet(
  BuildContext context, {
  Limit? limit,
  LimitKind? kind,
}) => showQirshSheet<void>(
  context,
  builder: (_) => _LimitEditSheet(limit: limit, initialKind: kind),
);

class _LimitEditSheet extends ConsumerStatefulWidget {
  const _LimitEditSheet({this.limit, this.initialKind});

  final Limit? limit;
  final LimitKind? initialKind;

  @override
  ConsumerState<_LimitEditSheet> createState() => _LimitEditSheetState();
}

class _LimitEditSheetState extends ConsumerState<_LimitEditSheet> {
  late LimitKind _kind = widget.limit?.kind ?? widget.initialKind ?? LimitKind.category;
  late String? _targetId = widget.limit?.targetId;
  late final _amount = TextEditingController(
    text: widget.limit == null
        ? ''
        : ref.amountText(
            Money(widget.limit!.amount, widget.limit!.currency),
          ),
  );
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickTarget() async {
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    final tags = ref.read(tagsProvider).value ?? const <Tag>[];
    final options = _kind == LimitKind.category
        ? [
            for (final c in categories)
              (value: c.id, label: categoryLabel(context, c), leading: null),
          ]
        : [
            for (final t in tags)
              (value: t.id, label: t.name, leading: null),
          ];
    final picked = await showPickerSheet<String>(
      context,
      title: context.tr(
        _kind == LimitKind.category ? 'chooseCategoryTitle' : 'chooseTag',
      ),
      selected: _targetId ?? '',
      options: options,
    );
    if (picked != null && mounted) {
      setState(() => _targetId = picked.value);
    }
  }

  Future<void> _save(Money amount, String targetId) async {
    if (_saving) return;
    setState(() => _saving = true);
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(budgetsRepositoryProvider)
          .setLimit(kind: _kind, targetId: targetId, amount: amount),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    final limit = widget.limit;
    if (limit == null) return;
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(budgetsRepositoryProvider)
          .removeLimit(limit.kind, limit.targetId),
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currency =
        ref.watch(settingsProvider).value?.defaultCurrency ??
        widget.limit?.currency ??
        'EGP';
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final tags = ref.watch(tagsProvider).value ?? const <Tag>[];
    final spend = ref.watch(monthSpendProvider).value;
    final category = _kind == LimitKind.category
        ? categories.where((c) => c.id == _targetId).firstOrNull
        : null;
    final tag = _kind == LimitKind.tag
        ? tags.where((t) => t.id == _targetId).firstOrNull
        : null;
    final targetName = _kind == LimitKind.category
        ? (category == null ? null : categoryLabel(context, category))
        : tag?.name;
    final parsed = ref.parseMoney(_amount.text, currency);
    final invalid = _amount.text.trim().isNotEmpty && parsed == null;
    final showTarget = widget.limit == null || _targetId == null || _kind != widget.limit!.kind;
    final spentMinor = _targetId == null || spend == null
        ? 0
        : _kind == LimitKind.category
        ? spend.categoryConfirmed[_targetId] ?? 0
        : spend.tagConfirmed[_targetId] ?? 0;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String fmt(int minor) => moneyShortLine(
      Money(minor, currency),
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    final overBy = parsed == null ? 0 : spentMinor - parsed.minorUnits;
    final Widget headerIcon;
    if (_kind == LimitKind.category && category != null) {
      final style = categoryStyleOf(
        category.builtIn,
        category.colour,
        category.icon,
      );
      headerIcon = CircleAvatar(
        radius: 20,
        backgroundColor: style.colour.withValues(alpha: 0.18),
        foregroundColor: style.colour,
        child: Icon(style.icon, size: 20),
      );
    } else {
      headerIcon = CircleAvatar(
        radius: 20,
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.primary,
        child: Icon(
          _kind == LimitKind.tag ? Icons.sell_outlined : Icons.percent,
          size: 20,
        ),
      );
    }
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      children: [
        Row(
          spacing: 12,
          children: [
            headerIcon,
            Expanded(
              child: Text(
                targetName == null
                    ? context.tr('newLimit')
                    : context.tr('limitFor', args: [targetName]),
                style: theme.textTheme.titleLarge!.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SegmentedControl<LimitKind>(
          options: [
            SegmentedOption(LimitKind.category, context.tr('category')),
            SegmentedOption(LimitKind.tag, context.tr('tag')),
          ],
          selected: _kind,
          onChanged: (k) => setState(() {
            _kind = k;
            _targetId = null;
          }),
        ),
        if (showTarget) ...[
          const SizedBox(height: 16),
          CaptionedField(
            caption: context.tr(
              _kind == LimitKind.category ? 'category' : 'tag',
            ),
            child: Semantics(
              button: true,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const Key('limitTarget'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: _pickTarget,
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheme.outline),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            targetName ??
                                context.tr(
                                  _kind == LimitKind.category
                                      ? 'chooseCategoryTitle'
                                      : 'chooseTag',
                                ),
                            style: theme.textTheme.bodyLarge!.copyWith(
                              color: targetName == null
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        CaptionedField(
          caption: context.tr('eachMonth'),
          child: AmountRestyler(
            controller: _amount,
            currency: currency,
            onRestyled: () => setState(() {}),
            child: TextFormField(
              key: const Key('limitAmount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [ref.moneyFormatter(currency)],
              textDirection: TextDirection.ltr,
              textAlign: numberAlign(context),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: _currencyPrefix(context, currency),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
                hintText: ref.digits('0'),
                errorText: invalid ? context.tr('amountInvalid') : null,
              ),
            ),
          ),
        ),
        if (_targetId != null && parsed != null && parsed.minorUnits > 0) ...[
          const SizedBox(height: 12),
          Row(
            spacing: 8,
            children: [
              if (overBy > 0)
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: scheme.error,
                ),
              Expanded(
                child: Text(
                  overBy > 0
                      ? context.tr(
                          'thisMonthSpentOver',
                          args: [fmt(spentMinor), fmt(overBy)],
                        )
                      : context.tr(
                          'thisMonthSpent',
                          args: [fmt(spentMinor)],
                        ),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontSize: 13,
                    color: overBy > 0 ? scheme.error : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        PillButton(
          key: const Key('saveLimit'),
          label: context.tr('save'),
          onPressed:
              (_saving || _targetId == null || parsed == null || parsed.minorUnits <= 0)
              ? null
              : () => _save(parsed, _targetId!),
        ),
        if (widget.limit != null) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            key: const Key('removeLimit'),
            style: TextButton.styleFrom(
              foregroundColor: scheme.error,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _saving ? null : _remove,
            icon: const Icon(Icons.delete_outline),
            label: Text(context.tr('removeLimit')),
          ),
        ],
      ],
    );
  }
}

