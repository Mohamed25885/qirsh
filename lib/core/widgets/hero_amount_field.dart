import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';

/// The big, light-weight number an Entry form is built around: a borderless
/// amount field, left to right in every language (docs/design/theme.md).
class HeroAmountField extends StatelessWidget {
  const HeroAmountField({
    super.key,
    required this.controller,
    required this.currency,
    this.autofocus = false,
    this.hintText,
    this.onChanged,
  });

  final TextEditingController controller;
  final String currency;
  final bool autofocus;
  final String? hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    const noBorder = OutlineInputBorder(borderSide: BorderSide.none);
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      onChanged: onChanged,
      style: Theme.of(
        context,
      ).textTheme.displaySmall!.copyWith(fontWeight: FontWeight.w300),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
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
  }
}
