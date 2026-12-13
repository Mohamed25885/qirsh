import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../core/format_money.dart';
import '../../core/widgets/dialogs.dart';
import '../../domain/money.dart';

/// Asks for the real amount of an estimated Pending Entry, filled with the
/// estimate (ADR 0023). Null when cancelled.
Future<Money?> askRealAmount(BuildContext context, Money estimate) =>
    showInputDialog<Money>(
      context,
      title: context.tr('realAmount'),
      parse: (t) => Money.tryParse(t, estimate.currency),
      invalidText: context.tr('amountInvalid'),
      initialText: plainAmount(estimate),
      prefix: '${estimate.currency} ',
      confirmLabel: context.tr('confirm'),
      numeric: true,
      fieldKey: const Key('realAmount'),
      confirmKey: const Key('realAmountOk'),
    );
