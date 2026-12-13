import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';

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
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final pill = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(currency, style: const TextStyle(fontWeight: FontWeight.w600)),
        if (onCurrency != null) const Icon(Icons.arrow_drop_down, size: 20),
      ],
    );
    final field = TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      // Next to the pill, which is on the right in Arabic.
      textAlign: rtl ? TextAlign.right : TextAlign.left,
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
    // The pill is a selected chip: filled, semi-bold, 40 high.
    final selected = WidgetStatePropertyAll<Color?>(
      theme.colorScheme.secondaryContainer,
    );
    return Row(
      children: [
        onCurrency == null
            ? Chip(
                key: currencyKey,
                label: pill,
                color: selected,
                side: BorderSide.none,
              )
            : ActionChip(
                key: currencyKey,
                label: pill,
                color: selected,
                side: BorderSide.none,
                onPressed: onCurrency,
              ),
        const SizedBox(width: 12),
        Expanded(child: field),
      ],
    );
  }
}
