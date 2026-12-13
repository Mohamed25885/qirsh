import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../motion/motion.dart';
import 'money_text.dart';

/// The one strong number of a screen, read-only: a light (w300) figure with
/// the code and the cents smaller and muted, in a left-to-right isolate
/// (docs/design/theme.md). The editable twin is HeroAmountField.
///
/// [size] is the figure's size: 52 for a screen's hero, 34 or 28 for a
/// smaller one; the code and cents scale with it.
class BigMoney extends StatelessWidget {
  const BigMoney(this.money, {super.key, this.size = 52});

  final Money money;
  final double size;

  @override
  // A changed figure cross-fades; it never counts up.
  Widget build(BuildContext context) => CrossFade(
    value: money,
    child: MoneyText(
      money,
      hero: true,
      style: Theme.of(
        context,
      ).textTheme.displayMedium!.copyWith(fontSize: size),
    ),
  );
}
