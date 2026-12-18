import 'package:material_ui/material_ui.dart';

import 'qirsh_sheet.dart';

/// One choice of a [showPickerSheet]: the [value] it returns, its [label], and
/// an optional mark before the label.
typedef PickerOption<T> = ({T value, String label, Widget? leading});

/// A short single choice (Remind me, a filter, a language) in a [QirshSheet]:
/// round radio rows, the picked one filled. Picking closes the sheet and
/// returns `(value: …)`; a sheet closed any other way returns null, so a
/// null [PickerOption.value] ("All") can be told from "nothing picked".
/// [expanding] is for a long list (the 31 days of a month): it opens at half
/// height, grows as it scrolls and has an × (see [showExpandingQirshSheet]).
Future<({T value})?> showPickerSheet<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> options,
  required T selected,
  bool expanding = false,
}) => expanding
    ? showExpandingQirshSheet<({T value})>(
        context,
        title: title,
        builder: (_, controller) => PickerSheet<T>(
          options: options,
          selected: selected,
          controller: controller,
        ),
      )
    : showQirshSheet<({T value})>(
        context,
        title: title,
        builder: (_) => PickerSheet<T>(options: options, selected: selected),
      );

/// The rows [showPickerSheet] shows.
class PickerSheet<T> extends StatelessWidget {
  const PickerSheet({
    super.key,
    required this.options,
    required this.selected,
    this.controller,
  });

  final List<PickerOption<T>> options;
  final T selected;

  /// The scroll controller of an expanding sheet, which the list must use.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      controller: controller,
      shrinkWrap: controller == null,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      children: [
        for (final o in options)
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: o.value == selected,
            child: InkWell(
              key: Key('pick:${o.label}'),
              onTap: () => Navigator.of(context).pop((value: o.value)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: o.value == selected
                                ? scheme.primary
                                : scheme.outline,
                            width: o.value == selected ? 6 : 2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (o.leading != null) ...[
                        o.leading!,
                        const SizedBox(width: 10),
                      ],
                      Expanded(child: Text(o.label)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
