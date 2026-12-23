import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../domain/receipt_reading.dart';

/// What the on-device model read otherwise than the rules (ADR 0063). A tap
/// puts it in the form.
class ModelReading extends StatelessWidget {
  const ModelReading(
    this.other, {
    super.key,
    required this.amount,
    required this.day,
    required this.onPicked,
  });

  final ReceiptDraft other;

  /// Its amount and day, as the form writes them.
  final String? amount;
  final String? day;

  /// Called with only the part that was picked.
  final ValueChanged<ReceiptDraft> onPicked;

  @override
  Widget build(BuildContext context) {
    Widget chip(String name, String label, ReceiptDraft part) => ActionChip(
      key: Key('modelRead.$name'),
      label: Text(label),
      onPressed: () => onPicked(part),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionCaption(context.tr('models.readOther')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              if (amount case final amount?)
                chip('amount', amount, ReceiptDraft(amount: other.amount)),
              if (day case final day?)
                chip('day', day, ReceiptDraft(day: other.day)),
              if (other.title case final title?)
                chip('title', title, ReceiptDraft(title: title)),
            ],
          ),
        ],
      ),
    );
  }
}
