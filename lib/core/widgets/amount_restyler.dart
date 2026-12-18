import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../money_input_formatter.dart';
import '../number_marks.dart';

/// Around a money field whose currency can change: when it does, the typed
/// value is kept and written again in the new currency's style under the
/// Number format (EUR "1.234,50" becomes EGP "1,234.50"). [onRestyled] lets
/// the form redraw what it works out from the text.
class AmountRestyler extends ConsumerStatefulWidget {
  const AmountRestyler({
    super.key,
    required this.controller,
    required this.currency,
    this.onRestyled,
    required this.child,
  });

  final TextEditingController controller;
  final String currency;
  final VoidCallback? onRestyled;
  final Widget child;

  @override
  ConsumerState<AmountRestyler> createState() => _AmountRestylerState();
}

class _AmountRestylerState extends ConsumerState<AmountRestyler> {
  @override
  void didUpdateWidget(AmountRestyler old) {
    super.didUpdateWidget(old);
    if (old.currency == widget.currency) return;
    final setting = ref.read(numberMarksProvider).value;
    if (setting == null) return;
    final from = setting.resolve(old.currency);
    final to = setting.resolve(widget.currency);
    if (from == to) return;
    final controller = widget.controller;
    // After this build: a controller must not change while fields build.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final text = MoneyInputFormatter.restyle(controller.text, from, to);
      if (text == controller.text) return;
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      widget.onRestyled?.call();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
