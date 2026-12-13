import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/rows.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';

/// Asks the user for a rate; null if cancelled.
Future<Rate?> showRateDialog(
  BuildContext context, {
  required String currency,
  required String home,
}) => showInputDialog<Rate>(
  context,
  title: context.tr('typeRate'),
  parse: Rate.tryParse,
  invalidText: context.tr('rateInvalid'),
  prefix: '1 $currency = ',
  suffix: ' $home',
  numeric: true,
  fieldKey: const Key('rateField'),
);

/// The Day's Rate row: the rate, whether it is old or typed, and what
/// [amount] comes to in [home]. Tapping it ([onTap]) types another rate. Shared
/// by the Add Entry form and the quick-entry confirm screen. [titleKey] is the
/// translation of its title.
class DayRateTile extends ConsumerWidget {
  const DayRateTile({
    super.key,
    required this.currency,
    required this.home,
    required this.loading,
    required this.amount,
    required this.rate,
    required this.onTap,
    this.titleKey = 'dayRate',
  });

  final String currency;
  final String home;
  final bool loading;
  final Money? amount;
  final DayRate? rate;
  final VoidCallback onTap;
  final String titleKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final rate = this.rate;
    final amount = this.amount;
    final converted = rate == null || amount == null
        ? null
        : rate.rate.convert(amount, home);
    return NavRow(
      key: const Key('dayRate'),
      title: context.tr(titleKey),
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loading
                ? context.tr('rateLoading')
                : rate == null
                ? context.tr('rateMissing')
                : rateLine(currency, rate.rate, home, digits: ref.digits),
          ),
          if (rate?.kind == RateKind.stale)
            Text(context.tr('rateStale'), style: muted),
          if (rate?.kind == RateKind.manual)
            Text(context.tr('rateTyped'), style: muted),
          if (converted != null)
            Wrap(
              spacing: 6,
              children: [Text(context.tr('about')), MoneyText(converted)],
            ),
        ],
      ),
      onTap: onTap,
    );
  }
}
