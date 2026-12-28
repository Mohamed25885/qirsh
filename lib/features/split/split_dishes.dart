import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/add_chip.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/person.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/bill_split.dart';
import '../../domain/money.dart';
import 'split_text.dart';
import 'unclear_lines.dart';

/// The dishes of a bill and who shared each one.
class SplitDishesStep extends ConsumerWidget {
  const SplitDishesStep(
    this.split,
    this.onChanged, {
    super.key,
    required this.onDelete,
  });

  final BillSplit split;
  final ValueChanged<BillSplit> onChanged;
  final ValueChanged<int> onDelete;

  void _put(int index, SplitDish dish) {
    final dishes = [...split.dishes];
    if (index == dishes.length) {
      dishes.add(dish);
    } else {
      dishes[index] = dish;
    }
    onChanged(split.copyWith(dishes: dishes));
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, int index) async {
    final old = split.dishes.elementAtOrNull(index);
    final dish = await showQirshSheet<SplitDish>(
      context,
      title: context.tr(index == split.dishes.length ? 'addDish' : 'editDish'),
      builder: (_) =>
          _DishForm(dish: old, number: index + 1, currency: split.currency),
    );
    if (dish == null || !context.mounted) return;
    _put(index, dish);
    // A corrected number, not just a better name.
    if (old?.layout case final layout?
        when dish.price != old!.price || dish.quantity != old.quantity) {
      await saveOrShowError(
        context,
        () => ref.read(savedAnswersRepositoryProvider).doubtLayout(layout),
      );
    }
  }

  Future<void> _splitPartly(BuildContext context, int index) async {
    final dish = await showQirshSheet<SplitDish>(
      context,
      builder: (_) => _PartialSplit(split, split.dishes[index]),
    );
    if (dish != null && context.mounted) _put(index, dish);
  }

  void _toggle(BuildContext context, int index, String id) {
    final dish = split.dishes[index];
    // The parts of a Partial Split would no longer add up.
    if (dish.percents != null) {
      _splitPartly(context, index);
      return;
    }
    _put(
      index,
      dish.copyWith(
        eaters: [
          for (final p in split.everyone)
            if (dish.eaters.contains(p) != (p == id)) p,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: scheme.onSurfaceVariant,
    );
    final say = SplitText(context, ref);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          context.tr(split.dishes.isEmpty ? 'noDishesYet' : 'dishesNote'),
          style: muted,
        ),
        if (split.unclear.isNotEmpty) UnclearLinesCard(split, onChanged),
        for (final (i, dish) in split.dishes.indexed)
          Card(
            key: Key('dish.$i'),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  key: Key('editDish.$i'),
                  onTap: () => _edit(context, ref, i),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Text(
                            say.dish(dish),
                            style: theme.textTheme.bodyLarge!.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          say.money(dish.price, split.currency),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                ),
                if (dish.check)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: CheckNote(
                      context.tr('receiptLines.checkPrice'),
                      key: Key('checkDish.$i'),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(context.tr('whoAteThis'), style: muted),
                      ),
                      IconButton(
                        key: Key('partial.$i'),
                        tooltip: context.tr('partialSplit'),
                        icon: Icon(Icons.percent, color: scheme.primary),
                        onPressed: () => _splitPartly(context, i),
                      ),
                      IconButton(
                        key: Key('copyDish.$i'),
                        tooltip: context.tr('duplicate'),
                        icon: const Icon(Icons.copy_outlined),
                        onPressed: () => onChanged(
                          split.copyWith(
                            dishes: [...split.dishes]..insert(i + 1, dish),
                          ),
                        ),
                      ),
                      IconButton(
                        key: Key('deleteDish.$i'),
                        tooltip: context.tr('delete'),
                        icon: Icon(Icons.delete_outline, color: scheme.error),
                        onPressed: () => onDelete(i),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: ChipRow(
                    inset: 16,
                    children: [
                      for (final id in split.everyone)
                        if (dish.percents == null || dish.eaters.contains(id))
                          PersonChip(
                            key: Key('ate.$i.$id'),
                            id: id,
                            name: say.name(split, id),
                            selected: dish.eaters.contains(id),
                            percent: dish.percents?[id] == null
                                ? null
                                : say.percent(dish.percents![id]!),
                            onTap: () => _toggle(context, i, id),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        AddBox(
          key: const Key('addDish'),
          label: context.tr('addDish'),
          onTap: () => _edit(context, ref, split.dishes.length),
        ),
      ],
    );
  }
}

/// A dish's name, how many, and what the line costs.
class _DishForm extends ConsumerStatefulWidget {
  const _DishForm({
    required this.dish,
    required this.number,
    required this.currency,
  });

  final SplitDish? dish;

  /// Its place in the bill: the name of a dish that has none.
  final int number;
  final String currency;

  @override
  ConsumerState<_DishForm> createState() => _DishFormState();
}

class _DishFormState extends ConsumerState<_DishForm> {
  late final _name = TextEditingController(text: widget.dish?.name);
  late final _count = TextEditingController(
    text: '${widget.dish?.quantity ?? 1}',
  );
  late final _price = TextEditingController(
    text: widget.dish == null
        ? ''
        : ref.amountText(Money(widget.dish!.price, widget.currency)),
  );

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final price = ref.parseMoney(_price.text, widget.currency);
    final count = parseWholeNumber(_count.text);
    final ready = price != null && count != null && count > 0 && count < 1000;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaptionedField(
            sentenceCase: true,
            caption: context.tr('dishName'),
            child: TextField(
              key: const Key('dishName'),
              controller: _name,
              autofocus: widget.dish == null,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: CaptionedField(
                  sentenceCase: true,
                  caption: context.tr('dishCount'),
                  child: TextField(
                    key: const Key('dishCount'),
                    controller: _count,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    textAlign: numberAlign(context),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: CaptionedField(
                  sentenceCase: true,
                  caption: context.tr('dishPrice'),
                  child: TextField(
                    key: const Key('dishPrice'),
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textDirection: TextDirection.ltr,
                    textAlign: numberAlign(context),
                    inputFormatters: [ref.moneyFormatter(widget.currency)],
                    decoration: InputDecoration(
                      prefixIcon: CurrencyPrefix(widget.currency),
                      hintText: ref.digits('0'),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
            ],
          ),
          PillButton(
            key: const Key('saveDish'),
            label: context.tr('save'),
            onPressed: !ready
                ? null
                : () => Navigator.of(context).pop(
                    (widget.dish ?? const SplitDish(name: '', price: 0))
                        .settledAs(
                          name: _name.text.trim().isEmpty
                              ? ref.digits(
                                  context.tr(
                                    'dishNumber',
                                    args: ['${widget.number}'],
                                  ),
                                )
                              : _name.text.trim(),
                          price: price.minorUnits,
                          quantity: count,
                          layout:
                              price.minorUnits == widget.dish?.price &&
                                  count == widget.dish?.quantity
                              ? widget.dish?.layout
                              : null,
                        ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The Partial Split sheet: a tick and a whole percent for each Person, which
/// must reach 100.
class _PartialSplit extends ConsumerStatefulWidget {
  const _PartialSplit(this.split, this.dish);

  final BillSplit split;
  final SplitDish dish;

  @override
  ConsumerState<_PartialSplit> createState() => _PartialSplitState();
}

class _PartialSplitState extends ConsumerState<_PartialSplit> {
  late final _ticked = {...widget.dish.eaters};
  late final Map<String, TextEditingController> _parts;

  @override
  void initState() {
    super.initState();
    final now = widget.dish.percents ?? equalPercents(_order(_ticked));
    _parts = {
      for (final id in widget.split.everyone)
        id: TextEditingController(text: now[id] == null ? '' : '${now[id]}'),
    };
  }

  @override
  void dispose() {
    for (final c in _parts.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _order(Set<String> ids) => [
    for (final id in widget.split.everyone)
      if (ids.contains(id)) id,
  ];

  /// What each ticked Person has; null for text that isn't a whole number.
  Map<String, int?> get _percents => {
    for (final id in _order(_ticked))
      id: _parts[id]!.text.trim().isEmpty
          ? 0
          : parseWholeNumber(_parts[id]!.text),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final say = SplitText(context, ref);
    final percents = _percents;
    final readable = percents.values.every((p) => p != null && p >= 0);
    final sum = percents.values.fold(0, (s, p) => s + (p ?? 0));
    final left = 100 - sum;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  say.dish(widget.dish),
                  style: theme.textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                say.money(widget.dish.price, widget.split.currency),
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
          Text(
            context.tr('partialNote'),
            style: theme.textTheme.bodyMedium!.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          for (final (i, id) in widget.split.everyone.indexed) ...[
            if (i > 0) const Divider(height: 1),
            Row(
              spacing: 8,
              children: [
                Checkbox(
                  key: Key('partTick.${say.name(widget.split, id)}'),
                  value: _ticked.contains(id),
                  semanticLabel: say.name(widget.split, id),
                  onChanged: (on) => setState(() {
                    if (on!) {
                      _ticked.add(id);
                    } else {
                      _ticked.remove(id);
                      _parts[id]!.clear();
                    }
                  }),
                ),
                PersonAvatar(
                  id: id,
                  name: say.name(widget.split, id),
                  size: 36,
                ),
                Expanded(child: Text(say.name(widget.split, id))),
                SizedBox(
                  width: 104,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: TextField(
                      key: Key('part.$id'),
                      controller: _parts[id],
                      enabled: _ticked.contains(id),
                      keyboardType: TextInputType.number,
                      textDirection: TextDirection.ltr,
                      textAlign: numberAlign(context),
                      decoration: InputDecoration(
                        suffixText: '%',
                        hintText: ref.digits('0'),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: (sum / 100).clamp(0, 1),
                    minHeight: 8,
                    color: sum > 100 ? scheme.error : scheme.primary,
                    backgroundColor: scheme.surfaceContainerHigh,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  switch (left) {
                    0 => say.percent(100),
                    < 0 => context.tr(
                      'percentTooMuch',
                      args: [say.percent(-left)],
                    ),
                    _ => context.tr('percentLeft', args: [say.percent(left)]),
                  },
                  key: const Key('percentLeft'),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                    color: left < 0 ? scheme.error : null,
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('splitEqually'),
              onPressed: _ticked.isEmpty
                  ? null
                  : () => setState(() {
                      for (final MapEntry(:key, :value) in equalPercents(
                        _order(_ticked),
                      ).entries) {
                        _parts[key]!.text = '$value';
                      }
                    }),
              child: Text(context.tr('splitEqually')),
            ),
          ),
          const SizedBox(height: 8),
          PillButton(
            key: const Key('partialDone'),
            label: context.tr('done'),
            onPressed: !readable || left != 0
                ? null
                : () => Navigator.of(context).pop(
                    widget.dish.sharedBy({
                      for (final MapEntry(:key, :value) in percents.entries)
                        if (value! > 0) key: value,
                    }),
                  ),
          ),
          if (left != 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                ref.digits(context.tr('partialMust')),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall!.copyWith(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
