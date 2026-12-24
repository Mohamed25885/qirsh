import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../../domain/receipt_reading.dart';

/// What the rules and the on-device model read differently (ADR 0063). A tap
/// puts one in the form.
class ModelReading extends StatelessWidget {
  const ModelReading(
    this.rules, {
    super.key,
    required this.money,
    required this.day,
    required this.takes,
    required this.onPicked,
  });

  /// With what the model said in [ReceiptDraft.other].
  final ReceiptDraft rules;

  final String Function(Money amount) money;
  final String Function(CalendarDay day) day;

  /// Whether the form can take an amount in its currency.
  final bool Function(Money amount) takes;

  /// Called with only the part that was picked.
  final ValueChanged<ReceiptDraft> onPicked;

  @override
  Widget build(BuildContext context) {
    final model = rules.other!;
    Widget chip(String name, String label, ReceiptDraft part) => ActionChip(
      key: Key(name),
      label: Text(label),
      onPressed: () => onPicked(part),
    );
    List<Widget> chips(String who, ReceiptDraft said) => [
      if (said.amount case final amount?
          when model.amount != null && takes(amount))
        chip('$who.amount', money(amount), ReceiptDraft(amount: amount)),
      if (said.day case final date? when model.day != null)
        chip('$who.day', day(date), ReceiptDraft(day: date)),
      if (said.title case final title? when model.title != null)
        chip('$who.title', title, ReceiptDraft(title: title)),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (caption, found) in [
            ('models.readRules', chips('rulesRead', rules)),
            ('models.readOther', chips('modelRead', model)),
          ])
            if (found.isNotEmpty) ...[
              SectionCaption(context.tr(caption)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: found),
            ],
        ],
      ),
    );
  }
}
