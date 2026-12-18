import 'package:easy_localization/easy_localization.dart';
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

/// Like [showQirshSheet], but for a long list: it opens at half the screen,
/// grows to nearly full as the list is scrolled, has an × to close, and
/// closes when its list is dragged down past half height (a test checks it).
/// [builder] gets the controller its list must use.
Future<T?> showExpandingQirshSheet<T>(
  BuildContext context, {
  String? title,
  required Widget Function(BuildContext, ScrollController) builder,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showMotionSheet<T>(
    context: context,
    isScrollControlled: true,
    // The sheet draws itself, so only its own height is coloured.
    backgroundColor: Colors.transparent,
    enableDrag: false,
    builder: (sheet) => DraggableScrollableSheet(
      expand: true,
      initialChildSize: 0.5,
      minChildSize: 0.25,
      snap: true,
      snapSizes: const [0.5, 0.92],
      maxChildSize: 0.92,
      shouldCloseOnMinExtent: true,
      builder: (_, controller) => DecoratedBox(
        key: const Key('expandingSheet'),
        decoration: ShapeDecoration(
          color: scheme.surfaceContainer,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: scheme.outlineVariant),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
        ),
        child: QirshSheet(
          title: title,
          fill: true,
          onClose: () => Navigator.of(sheet).pop(),
          child: builder(sheet, controller),
        ),
      ),
    ),
  );
}

/// The frame of a bottom sheet: a 36 × 4 grab handle, a 17 semi-bold [title]
/// and [child] under it, kept above the keyboard and the phone's edge. With
/// [onClose] it has an × at the end of the title line; with [fill] it takes
/// all the height it is given, and [child] the height left under the title.
class QirshSheet extends StatelessWidget {
  const QirshSheet({
    super.key,
    this.title,
    required this.child,
    this.onClose,
    this.fill = false,
  });

  final String? title;
  final Widget child;
  final VoidCallback? onClose;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Column(
          mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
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
            if (title != null || onClose != null)
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  18,
                  0,
                  onClose == null ? 18 : 6,
                  onClose == null ? 10 : 4,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: title == null
                          ? const SizedBox.shrink()
                          : Text(
                              title!,
                              style: theme.textTheme.titleMedium!.copyWith(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    if (onClose != null)
                      IconButton(
                        key: const Key('sheetClose'),
                        tooltip: context.tr('close'),
                        icon: const Icon(Icons.close),
                        onPressed: onClose,
                      ),
                  ],
                ),
              ),
            fill ? Expanded(child: child) : Flexible(child: child),
          ],
        ),
      ),
    );
  }
}
