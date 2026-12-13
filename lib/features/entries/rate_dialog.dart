import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/motion.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/rows.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';

/// Asks the user for a rate; null if cancelled.
Future<Rate?> showRateDialog(
  BuildContext context, {
  required String currency,
  required String home,
}) => showMotionDialog<Rate>(
  context: context,
  builder: (_) => RateDialog(currency: currency, home: home),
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

/// Asks for a rate: how many of [home] one [currency] buys.
class RateDialog extends StatefulWidget {
  const RateDialog({super.key, required this.currency, required this.home});

  final String currency;
  final String home;

  @override
  State<RateDialog> createState() => RateDialogState();
}

class RateDialogState extends State<RateDialog> {
  final _text = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _ok() {
    final rate = Rate.tryParse(_text.text);
    if (rate == null) {
      setState(() => _invalid = true);
    } else {
      Navigator.of(context).pop(rate);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.tr('typeRate')),
    content: TextField(
      key: const Key('rateField'),
      controller: _text,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        prefixText: '1 ${widget.currency} = ',
        suffixText: ' ${widget.home}',
        errorText: _invalid ? context.tr('rateInvalid') : null,
      ),
      onSubmitted: (_) => _ok(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(context.tr('cancel')),
      ),
      TextButton(onPressed: _ok, child: Text(context.tr('ok'))),
    ],
  );
}
