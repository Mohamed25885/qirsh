import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/number_marks.dart';
import '../number_marks.dart';
import 'amount_restyler.dart';

/// The amount field's controller: the cents after the decimal point show
/// smaller (22) and muted, as hero money does (docs/design/theme.md).
class HeroAmountController extends TextEditingController {
  HeroAmountController({super.text});

  /// The Number format, so the cents are told from the thousands marks. The
  /// field sets it as it builds.
  NumberMarks marks = NumberMarks.standard;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // A cent mark is the last decimal mark with only digits after it.
    final dot = text.lastIndexOf(RegExp('[${RegExp.escape(marks.decimal)}٫]'));
    if (dot < 0) return TextSpan(style: style, text: text);
    return TextSpan(
      style: style,
      children: [
        TextSpan(text: text.substring(0, dot)),
        TextSpan(
          text: text.substring(dot),
          style: TextStyle(
            fontSize: 22,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Where a number field's text sits: at the start of the line, as text
/// fields do, though its digits always run left to right.
TextAlign numberAlign(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? TextAlign.right
    : TextAlign.left;

/// The big, light-weight number an Entry form is built around: its currency
/// pill on the leading side, then a borderless amount field whose digits run
/// left to right in every language (docs/design/theme.md).
class HeroAmountField extends ConsumerWidget {
  const HeroAmountField({
    super.key,
    required this.controller,
    required this.currency,
    this.onCurrency,
    this.currencyKey,
    this.hintText,
    this.onChanged,
  });

  /// A [HeroAmountController] shows the cents muted.
  final TextEditingController controller;
  final String currency;

  /// Picks another currency. Without it the pill only shows the currency.
  final VoidCallback? onCurrency;
  final Key? currencyKey;
  final String? hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const noBorder = OutlineInputBorder(borderSide: BorderSide.none);
    final theme = Theme.of(context);
    final c = controller;
    if (c is HeroAmountController) c.marks = ref.marks.resolve(currency);
    final field = TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [ref.moneyFormatter(currency)],
      textDirection: TextDirection.ltr,
      // Next to the pill, which is on the right in Arabic.
      textAlign: numberAlign(context),
      onChanged: onChanged,
      style: theme.textTheme.displayMedium!.copyWith(
        fontSize: 56,
        fontWeight: FontWeight.w300,
        height: 1.05,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(vertical: 4),
        border: noBorder,
        enabledBorder: noBorder,
        focusedBorder: noBorder,
        errorBorder: noBorder,
        focusedErrorBorder: noBorder,
      ),
      validator: (text) => ref.parseMoney(text ?? '', currency) == null
          ? context.tr('amountInvalid')
          : null,
    );
    // The pill is a selected chip: filled, semi-bold, 40 high, with a ▾ when
    // it picks another currency.
    final onCurrency = this.onCurrency;
    final pill = Material(
      key: currencyKey,
      color: theme.colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onCurrency,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: 14,
            end: onCurrency == null ? 14 : 8,
          ),
          child: SizedBox(
            height: 40,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  currency,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                if (onCurrency != null)
                  Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return Row(
      children: [
        Semantics(button: onCurrency != null, child: pill),
        const SizedBox(width: 12),
        Expanded(
          child: AmountRestyler(
            controller: controller,
            currency: currency,
            onRestyled: () => onChanged?.call(controller.text),
            child: field,
          ),
        ),
      ],
    );
  }
}

/// The currency code at the start of a plain amount field, always in view: a
/// prefixText only shows once the field is used.
class CurrencyPrefix extends StatelessWidget {
  const CurrencyPrefix(this.currency, {super.key});

  final String currency;

  @override
  Widget build(BuildContext context) => Padding(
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
}
