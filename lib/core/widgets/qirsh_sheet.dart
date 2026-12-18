import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';

/// Opens [builder]'s content in a [QirshSheet], the one scaffold every bottom
/// sheet uses: radius-28 top corners with a 1 `outlineVariant` border, a drag handle, an optional [title], and
/// closing by dragging down. It opens with the motion layer's transition
/// (300 ms in, 200 ms out, none under Reduce motion).
Future<T?> showQirshSheet<T>(
  BuildContext context, {
  String? title,
  required WidgetBuilder builder,
}) => showMotionSheet<T>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
  shape: RoundedRectangleBorder(
    side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (context) => QirshSheet(title: title, child: builder(context)),
);

/// The frame of a bottom sheet: a 36 × 4 grab handle, a 17 semi-bold [title]
/// and [child] under it, kept above the keyboard and the phone's edge.
class QirshSheet extends StatelessWidget {
  const QirshSheet({super.key, this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                key: const Key('sheetHandle'),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: Text(
                  title!,
                  style: theme.textTheme.titleMedium!.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}
