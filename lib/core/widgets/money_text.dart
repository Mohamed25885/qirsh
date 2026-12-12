import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../digits.dart';
import '../format_money.dart';

/// An amount of money, as docs/design/theme.md shows money: the code before
/// the number, in a left-to-right isolate so nothing flips in Arabic, and in
/// the digits the phone is set to.
///
/// No minus sign is ever shown: a negative amount shows its size followed by
/// "below zero".
class MoneyText extends ConsumerWidget {
  const MoneyText(
    this.money, {
    super.key,
    this.hero = false,
    this.income = false,
    this.style,
  });

  final Money money;

  /// The one big figure of a screen: a light number, with the code and the
  /// cents smaller and muted.
  final bool hero;

  /// Income or a Refund: a leading + in green.
  final bool income;

  /// Defaults to the surrounding text style, or displayMedium for [hero].
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = moneyParts(
      money,
      Localizations.localeOf(context).toLanguageTag(),
      arabicIndicDigits: ref.watch(arabicIndicDigitsProvider).value ?? false,
    );
    var base = style ?? (hero ? theme.textTheme.displayMedium : null);
    if (hero) base = base!.copyWith(fontWeight: FontWeight.w300);
    if (income) {
      base = (base ?? const TextStyle()).copyWith(
        color: theme.colorScheme.tertiary,
      );
    }
    final small = hero
        ? TextStyle(
            fontSize: base!.fontSize! * 0.45,
            color: theme.colorScheme.onSurfaceVariant,
          )
        : null;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$ltrIsolateStart${income ? '+' : ''}'),
          TextSpan(text: '${p.currency} ', style: small),
          TextSpan(text: p.whole),
          TextSpan(text: p.fraction, style: small),
          const TextSpan(text: ltrIsolateEnd),
          if (p.sign.isNotEmpty)
            TextSpan(text: ' ${context.tr('belowZero')}', style: small),
        ],
      ),
      style: base,
    );
  }
}
