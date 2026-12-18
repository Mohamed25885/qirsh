import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../digits.dart';
import '../format_money.dart';
import '../number_marks.dart';
import '../theme.dart';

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
    this.owed = false,
    this.style,
  });

  final Money money;

  /// The one big figure of a screen: a light number, with the code and the
  /// cents smaller and muted.
  final bool hero;

  /// Income or a Refund: a leading + in green.
  final bool income;

  /// A Credit Card's balance: below zero reads "owed" instead of "below
  /// zero" (ADR 0015).
  final bool owed;

  /// Defaults to the surrounding text style, or a 52 light figure for [hero].
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = moneyParts(
      money,
      Localizations.localeOf(context).toLanguageTag(),
      marks: ref.marks,
    );
    // The hero is 52 with the code and cents at 22, as the design canvas.
    var base =
        style ??
        (hero ? theme.textTheme.displayMedium!.copyWith(fontSize: 52) : null);
    if (hero) base = base!.copyWith(fontWeight: FontWeight.w300, height: 1.05);
    if (income) {
      base = (base ?? const TextStyle()).copyWith(
        color: goodNewsText(theme.colorScheme),
      );
    }
    final small = hero
        ? TextStyle(
            fontSize: base!.fontSize! * 22 / 52,
            color: theme.colorScheme.onSurfaceVariant,
          )
        : null;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$ltrIsolateStart${income ? '+' : ''}'),
          TextSpan(text: '${p.currency} ', style: small),
          TextSpan(text: ref.digits(p.whole)),
          TextSpan(text: ref.digits(p.fraction), style: small),
          const TextSpan(text: ltrIsolateEnd),
          if (p.sign.isNotEmpty)
            TextSpan(
              text: ' ${context.tr(owed ? 'owed' : 'belowZero')}',
              style: small,
            ),
        ],
      ),
      style: base,
    );
  }
}
