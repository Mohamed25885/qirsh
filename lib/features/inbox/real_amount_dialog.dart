import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../core/format_money.dart';
import '../../core/motion/motion.dart';
import '../../core/widgets/pill_button.dart';
import '../../domain/money.dart';

/// Asks for the real amount of an estimated Pending Entry, filled with the
/// estimate (ADR 0023). Null when cancelled.
Future<Money?> askRealAmount(BuildContext context, Money estimate) =>
    showMotionDialog<Money>(
      context: context,
      builder: (_) => _RealAmountDialog(estimate),
    );

class _RealAmountDialog extends StatefulWidget {
  const _RealAmountDialog(this.estimate);

  final Money estimate;

  @override
  State<_RealAmountDialog> createState() => _RealAmountDialogState();
}

class _RealAmountDialogState extends State<_RealAmountDialog> {
  late final _text = TextEditingController(text: plainAmount(widget.estimate));
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.tr('realAmount')),
    content: Form(
      key: _form,
      child: TextFormField(
        key: const Key('realAmount'),
        controller: _text,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(prefixText: '${widget.estimate.currency} '),
        validator: (t) =>
            Money.tryParse(t ?? '', widget.estimate.currency) == null
            ? context.tr('amountInvalid')
            : null,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(context.tr('cancel')),
      ),
      PillButton(
        key: const Key('realAmountOk'),
        label: context.tr('confirm'),
        compact: true,
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.of(context)
              .pop(Money.tryParse(_text.text, widget.estimate.currency));
        },
      ),
    ],
  );
}
