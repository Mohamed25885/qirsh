import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../domain/rate.dart';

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
