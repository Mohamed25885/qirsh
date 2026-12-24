import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/number_marks.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/person.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../domain/bill_split.dart';
import '../../domain/installment.dart' show formatRateBp, parseRateBp;
import '../../domain/money.dart';
import 'split_text.dart';

/// What comes on top of the dishes: tax, service, discount, tip, delivery and
/// a deposit. [onInvalid] hears of a field whose text isn't a number.
class SplitExtrasStep extends ConsumerWidget {
  const SplitExtrasStep(
    this.split,
    this.onChanged, {
    super.key,
    required this.onInvalid,
  });

  final BillSplit split;
  final ValueChanged<BillSplit> onChanged;
  final void Function(String field, bool invalid) onInvalid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final say = SplitText(context, ref);
    final currency = split.currency;

    Widget percent(
      String field,
      int bp,
      ValueChanged<int> set, [
      String? sub,
    ]) => _ExtraRow(
      key: ValueKey('$field $currency'),
      field: field,
      subtitle: sub,
      initial: bp == 0 ? '' : formatRateBp(bp),
      suffix: '%',
      parse: (text) => switch (parseRateBp(text)) {
        final bp? when bp <= 10000 => bp,
        _ => null,
      },
      onChanged: set,
      onInvalid: (bad) => onInvalid(field, bad),
    );

    Widget amount(
      String field,
      int minor,
      ValueChanged<int> set, {
      String? error,
      Widget? below,
    }) => _ExtraRow(
      key: ValueKey('$field $currency'),
      field: field,
      initial: minor == 0 ? '' : ref.amountText(Money(minor, currency)),
      currency: currency,
      parse: (text) => ref.parseMoney(text, currency)?.minorUnits,
      onChanged: set,
      onInvalid: (bad) => onInvalid(field, bad),
      error: error,
      below: below,
    );

    Widget people(
      String caption,
      String field,
      bool Function(String) picked,
      ValueChanged<String> onTap,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            context.tr(caption),
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        ChipRow(
          inset: 16,
          children: [
            for (final id in split.everyone)
              PersonChip(
                key: Key('$field.$id'),
                id: id,
                name: say.name(split, id),
                selected: picked(id),
                onTap: () => onTap(id),
              ),
          ],
        ),
      ],
    );

    final shared = split.deliveredTo ?? {...split.everyone};
    final shares = split.shares;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCaption(context.tr('taxAndService')),
        InsetGroupedRows(
          children: [
            percent(
              'tax',
              split.taxBp,
              (bp) => onChanged(split.copyWith(taxBp: bp)),
              currency == 'EGP' ? ref.digits(context.tr('egyptVat')) : null,
            ),
            percent(
              'service',
              split.serviceBp,
              (bp) => onChanged(split.copyWith(serviceBp: bp)),
            ),
            ToggleRow(
              key: const Key('taxOnService'),
              title: context.tr('taxOnService'),
              subtitle: context.tr('taxOnServiceSub'),
              value: split.taxOnService,
              onChanged: (on) => onChanged(split.copyWith(taxOnService: on)),
            ),
            if (split.rounding != 0)
              ListTile(
                key: const Key('extra.rounding'),
                contentPadding: const EdgeInsetsDirectional.only(start: 16),
                title: Text(context.tr('extra_rounding')),
                subtitle: Text(context.tr('extra_roundingSub')),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      say.money(split.rounding, currency),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    IconButton(
                      key: const Key('removeRounding'),
                      tooltip: context.tr(
                        'removePerson',
                        args: [context.tr('extra_rounding')],
                      ),
                      icon: const Icon(Icons.close),
                      onPressed: () => onChanged(split.copyWith(rounding: 0)),
                    ),
                  ],
                ),
              ),
          ],
        ),
        SectionCaption(context.tr('otherExtras')),
        InsetGroupedRows(
          children: [
            amount(
              'discount',
              split.discount,
              (v) => onChanged(split.copyWith(discount: v)),
              error: split.discount > shares.dishes.minorUnits
                  ? context.tr('discountTooBig')
                  : null,
            ),
            amount('tip', split.tip, (v) => onChanged(split.copyWith(tip: v))),
            amount(
              'delivery',
              split.delivery,
              (v) => onChanged(split.copyWith(delivery: v)),
              error: split.delivery > 0 && shared.isEmpty
                  ? context.tr('pickSomeone')
                  : null,
              below: split.delivery == 0
                  ? null
                  : people(
                      'deliveryAmong',
                      'delivery',
                      shared.contains,
                      (id) => onChanged(
                        split.copyWith(
                          deliveredTo: () => shared.contains(id)
                              ? shared.difference({id})
                              : {...shared, id},
                        ),
                      ),
                    ),
            ),
            amount(
              'deposit',
              split.deposit,
              (v) => onChanged(split.copyWith(deposit: v)),
              error: split.deposit > shares.total.minorUnits
                  ? context.tr('depositTooBig')
                  : split.deposit > 0 && split.depositBy == null
                  ? context.tr('pickSomeone')
                  : null,
              below: split.deposit == 0
                  ? null
                  : people(
                      'whoPaidDeposit',
                      'deposit',
                      (id) => id == split.depositBy,
                      (id) => onChanged(split.copyWith(depositBy: () => id)),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One extra: its name, a small number field at the end, and what belongs to
/// it under both.
class _ExtraRow extends ConsumerStatefulWidget {
  const _ExtraRow({
    super.key,
    required this.field,
    required this.initial,
    required this.parse,
    required this.onChanged,
    required this.onInvalid,
    this.subtitle,
    this.suffix,
    this.currency,
    this.error,
    this.below,
  });

  final String field;
  final String initial;
  final int? Function(String) parse;
  final ValueChanged<int> onChanged;
  final ValueChanged<bool> onInvalid;
  final String? subtitle;
  final String? suffix;
  final String? currency;
  final String? error;
  final Widget? below;

  @override
  ConsumerState<_ExtraRow> createState() => _ExtraRowState();
}

class _ExtraRowState extends ConsumerState<_ExtraRow> {
  late final _text = TextEditingController(text: widget.initial);
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _read(String text) {
    // Nothing, or a plain zero, takes it off.
    final none = RegExp(r'^[0٠.,٫]*$').hasMatch(text.trim());
    final value = none ? 0 : widget.parse(text);
    final invalid = value == null;
    if (invalid != _invalid) {
      setState(() => _invalid = invalid);
      widget.onInvalid(invalid);
    }
    if (value != null) widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = _invalid ? context.tr('notANumber') : widget.error;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('extra_${widget.field}'),
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (widget.subtitle != null)
                      Text(
                        widget.subtitle!,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          fontSize: 13,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: widget.currency == null ? 112 : 156,
                child: Semantics(
                  label: context.tr('extra_${widget.field}'),
                  child: TextField(
                    key: Key('extra.${widget.field}'),
                    controller: _text,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textDirection: TextDirection.ltr,
                    textAlign: numberAlign(context),
                    inputFormatters: [
                      if (widget.currency case final currency?)
                        ref.moneyFormatter(currency),
                    ],
                    decoration: InputDecoration(
                      prefixIcon: widget.currency == null
                          ? null
                          : CurrencyPrefix(widget.currency!),
                      suffixText: widget.suffix,
                      hintText: ref.digits('0'),
                    ),
                    onChanged: _read,
                  ),
                ),
              ),
            ],
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(error, style: theme.inputDecorationTheme.errorStyle),
            ),
          if (widget.below != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: widget.below,
            ),
        ],
      ),
    );
  }
}
