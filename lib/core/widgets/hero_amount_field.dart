import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';

/// The amount field's controller: the cents after the decimal point show
/// smaller (22) and muted, as hero money does (docs/design/theme.md).
class HeroAmountController extends TextEditingController {
  HeroAmountController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final dot = text.lastIndexOf(RegExp('[.٫]'));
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
class HeroAmountField extends StatelessWidget {
  const HeroAmountField({
    super.key,
    required this.controller,
    required this.currency,
    this.onCurrency,
    this.currencyKey,
    this.autofocus = false,
    this.hintText,
    this.onChanged,
  });

  /// A [HeroAmountController] shows the cents muted.
  final TextEditingController controller;
  final String currency;

  /// Picks another currency. Without it the pill only shows the currency.
  final VoidCallback? onCurrency;
  final Key? currencyKey;
  final bool autofocus;
  final String? hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    const noBorder = OutlineInputBorder(borderSide: BorderSide.none);
    final theme = Theme.of(context);
    final field = TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
      validator: (text) => Money.tryParse(text ?? '', currency) == null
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
        Expanded(child: field),
      ],
    );
  }
}
