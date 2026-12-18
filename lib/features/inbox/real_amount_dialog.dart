import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../core/format_money.dart';
import '../../core/money_input_formatter.dart';
import '../../core/widgets/dialogs.dart';
import '../../domain/money.dart';
import '../../domain/number_marks.dart';

/// Asks for the real amount of an estimated Pending Entry, filled with the
/// estimate (ADR 0023), in the Number format [marks]. Null when cancelled.
Future<Money?> askRealAmount(
  BuildContext context,
  Money estimate,
  NumberMarks marks,
) => showInputDialog<Money>(
  context,
  title: context.tr('realAmount'),
  parse: (t) => Money.tryParse(t, estimate.currency, marks: marks),
  invalidText: context.tr('amountInvalid'),
  initialText: groupedAmount(
    plainAmount(estimate, marks: marks),
    marks: marks.resolve(estimate.currency),
  ),
  prefix: '${estimate.currency} ',
  confirmLabel: context.tr('confirm'),
  numeric: true,
  inputFormatters: [MoneyInputFormatter.of(marks, estimate.currency)],
  fieldKey: const Key('realAmount'),
  confirmKey: const Key('realAmountOk'),
);
