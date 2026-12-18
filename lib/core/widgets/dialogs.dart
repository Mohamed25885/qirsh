import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';

/// The frame of every dialog (docs/design/theme.md, "Delete and dialogs"):
/// radius 28, a 20 medium title, [content], and [actions] at the end, in
/// reading order. Actions wrap rather than overflow on a big text size.
class QirshDialog extends StatelessWidget {
  const QirshDialog({
    super.key,
    required this.title,
    this.content,
    required this.actions,
    this.icon,
  });

  final String title;

  /// A 48 round amber-tint icon above the title (the Settle dialog's
  /// warning).
  final IconData? icon;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      backgroundColor: theme.colorScheme.surfaceContainerHigh,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer.withAlpha(0x2E),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 24,
                    color: theme.colorScheme.errorContainer,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              title,
              style: theme.textTheme.titleLarge!.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (content != null) ...[const SizedBox(height: 10), content!],
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 4,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }
}

/// A dialog's action: primary text, semi-bold; amber when [destructive].
class DialogAction extends StatelessWidget {
  const DialogAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: destructive ? scheme.error : scheme.primary,
        minimumSize: const Size(64, 40),
        textStyle: Theme.of(context).textTheme.labelLarge!
            .copyWith(fontWeight: FontWeight.w600),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// A dialog's plain message.
Widget dialogMessage(BuildContext context, String text) =>
    Text(text, style: Theme.of(context).textTheme.bodyMedium);

/// Asks before deleting: a question as the [title], [message] saying what
/// happens to what is left, then Cancel and an amber Delete. True only for
/// Delete.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
}) async {
  final cancel = context.tr('cancel');
  final confirm = confirmLabel ?? context.tr('delete');
  final ok = await showMotionDialog<bool>(
    context: context,
    builder: (context) => QirshDialog(
      title: title,
      content: dialogMessage(context, message),
      actions: [
        DialogAction(
          label: cancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        DialogAction(
          label: confirm,
          destructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Says what must happen first, with one way out ([actionLabel], "Move
/// money") and OK. There is no Delete here. True when [actionLabel] was
/// tapped.
Future<bool> showBlockedDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String actionLabel,
}) async {
  final ok = context.tr('ok');
  final moved = await showMotionDialog<bool>(
    context: context,
    builder: (context) => QirshDialog(
      title: title,
      icon: Icons.warning_amber_rounded,
      content: dialogMessage(context, message),
      actions: [
        DialogAction(
          label: actionLabel,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        DialogAction(label: ok, onPressed: () => Navigator.of(context).pop()),
      ],
    ),
  );
  return moved == true;
}

/// One field and one decision: the real amount of an estimate, a typed rate,
/// a name. [parse] reads the text, or returns null for [invalidText], which
/// stays under the field until it is fixed. Null when cancelled.
Future<T?> showInputDialog<T extends Object>(
  BuildContext context, {
  required String title,
  String? line,
  required T? Function(String text) parse,
  required String invalidText,
  String initialText = '',
  String? prefix,
  String? suffix,
  String? label,
  String? confirmLabel,
  bool numeric = false,
  List<TextInputFormatter> inputFormatters = const [],
  Key? fieldKey,
  Key? confirmKey,
}) => showMotionDialog<T>(
  context: context,
  builder: (_) => InputDialog<T>(
    title: title,
    line: line,
    parse: parse,
    invalidText: invalidText,
    initialText: initialText,
    prefix: prefix,
    suffix: suffix,
    label: label,
    confirmLabel: confirmLabel,
    numeric: numeric,
    inputFormatters: inputFormatters,
    fieldKey: fieldKey,
    confirmKey: confirmKey,
  ),
);

class InputDialog<T extends Object> extends StatefulWidget {
  const InputDialog({
    super.key,
    required this.title,
    this.line,
    required this.parse,
    required this.invalidText,
    this.initialText = '',
    this.prefix,
    this.suffix,
    this.label,
    this.confirmLabel,
    this.numeric = false,
    this.inputFormatters = const [],
    this.fieldKey,
    this.confirmKey,
  });

  final String title;

  /// A muted line above the field ("Electricity bill · estimated EGP 900").
  final String? line;
  final T? Function(String text) parse;
  final String invalidText;
  final String initialText;
  final String? prefix;
  final String? suffix;
  final String? label;
  final String? confirmLabel;

  /// Digits and a point, run left to right.
  final bool numeric;

  /// Shapes what is typed, such as a money field's thousands marks.
  final List<TextInputFormatter> inputFormatters;
  final Key? fieldKey;
  final Key? confirmKey;

  @override
  State<InputDialog<T>> createState() => _InputDialogState<T>();
}

class _InputDialogState<T extends Object> extends State<InputDialog<T>> {
  late final _text = TextEditingController(text: widget.initialText);
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _ok() {
    final value = widget.parse(_text.text);
    if (value == null) {
      setState(() => _invalid = true);
    } else {
      Navigator.of(context).pop(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return QirshDialog(
      title: widget.title,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.line != null) ...[
            Text(
              widget.line!,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            key: widget.fieldKey,
            controller: _text,
            inputFormatters: widget.inputFormatters,
            keyboardType: widget.numeric
                ? const TextInputType.numberWithOptions(decimal: true)
                : null,
            textDirection: widget.numeric ? TextDirection.ltr : null,
            textCapitalization: widget.numeric
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: widget.label,
              prefixText: widget.prefix,
              suffixText: widget.suffix,
              errorText: _invalid ? widget.invalidText : null,
            ),
            onSubmitted: (_) => _ok(),
          ),
        ],
      ),
      actions: [
        DialogAction(
          label: context.tr('cancel'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        DialogAction(
          key: widget.confirmKey,
          label: widget.confirmLabel ?? context.tr('ok'),
          onPressed: _ok,
        ),
      ],
    );
  }
}
